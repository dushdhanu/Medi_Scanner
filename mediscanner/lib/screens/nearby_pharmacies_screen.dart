import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/language_service.dart';
import '../services/location_and_pharmacy_service.dart';
import '../theme/app_theme.dart';

/// Location-aware Nearby Pharmacy Finder:
/// - Automatically detects whether GPS/Location is ON
/// - Prompts with a 1-tap "Turn On Location" button when GPS is OFF
/// - Auto-refreshes the moment the user turns Location ON and returns to the app
/// - Lists real nearby pharmacies sorted by exact distance with 1-tap Directions & Call
/// - Also provides a 1-tap "Open Google Maps" button centered on the user's exact GPS coordinates
class NearbyPharmaciesScreen extends StatefulWidget {
  const NearbyPharmaciesScreen({super.key});

  @override
  State<NearbyPharmaciesScreen> createState() => _NearbyPharmaciesScreenState();
}

class _NearbyPharmaciesScreenState extends State<NearbyPharmaciesScreen>
    with WidgetsBindingObserver {
  bool _isLoading = true;
  bool _isRefreshingPharmacies = false;
  DeviceLocationResult? _locationResult;
  String? _areaName;
  List<NearbyPharmacy> _pharmacies = const [];
  int _radiusMeters = 5000;
  bool _waitingForLocationSettings = false;

  bool get _isSinhala => LanguageService.isSinhala;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _detectLocationAndLoadPharmacies();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Auto-detect when the user turns Location ON in Android Settings and returns!
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        (_waitingForLocationSettings ||
            _locationResult == null ||
            !_locationResult!.isOk)) {
      _waitingForLocationSettings = false;
      _detectLocationAndLoadPharmacies();
    }
  }

  Future<void> _detectLocationAndLoadPharmacies() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
    });

    final loc = await DeviceLocationService.getCurrentLocation();
    if (!mounted) return;

    setState(() {
      _locationResult = loc;
    });

    if (loc.isOk) {
      await _loadPharmaciesForCoordinates(
        loc.latitude!,
        loc.longitude!,
        autoExpandIfEmpty: true,
      );
    } else {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadPharmaciesForCoordinates(
    double lat,
    double lng, {
    bool autoExpandIfEmpty = false,
  }) async {
    if (!mounted) return;
    setState(() {
      _isRefreshingPharmacies = true;
    });

    final areaFuture = DeviceLocationService.reverseGeocodeArea(lat, lng);
    var results = await DeviceLocationService.fetchNearbyPharmacies(
      latitude: lat,
      longitude: lng,
      radiusMeters: _radiusMeters,
    );

    // If user is in a quieter area with 0 mapped pharmacies within 5km, widen automatically to 10km
    if (results.isEmpty && autoExpandIfEmpty && _radiusMeters < 10000) {
      _radiusMeters = 10000;
      results = await DeviceLocationService.fetchNearbyPharmacies(
        latitude: lat,
        longitude: lng,
        radiusMeters: _radiusMeters,
      );
    }

    final area = await areaFuture;
    if (!mounted) return;

    setState(() {
      _pharmacies = results;
      _areaName = area ?? _areaName;
      _isLoading = false;
      _isRefreshingPharmacies = false;
    });
  }

  Future<void> _openGoogleMapsSearch() async {
    final ok = await DeviceLocationService.openGoogleMaps(
      latitude: _locationResult?.latitude,
      longitude: _locationResult?.longitude,
      query: 'pharmacy',
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isSinhala
                ? 'Google Maps විවෘත කිරීමට නොහැකි විය. කරුණාකර Google Maps යෙදුම ස්ථාපනය කර ඇත්දැයි පරීක්ෂා කරන්න.'
                : 'Could not open Google Maps. Please ensure Google Maps or a browser is installed.',
          ),
        ),
      );
    }
  }

  Future<void> _openDirectionsToPharmacy(NearbyPharmacy pharmacy) async {
    final ok = await DeviceLocationService.openGoogleMaps(
      latitude: pharmacy.latitude,
      longitude: pharmacy.longitude,
      label: pharmacy.name,
      navigate: true,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isSinhala
                ? 'මාර්ග සිතියම විවෘත කිරීමට නොහැකි විය.'
                : 'Unable to launch map directions.',
          ),
        ),
      );
    }
  }

  Future<void> _callPharmacy(String phone) async {
    final ok = await DeviceLocationService.dialNumber(phone);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isSinhala
                ? 'ඇමතුම විවෘත කළ නොහැක: $phone'
                : 'Could not open dialer for: $phone',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final btnColor = AppTheme.getButtonColor(isDark);

    return ValueListenableBuilder<AppLanguage>(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, _, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              _isSinhala ? 'ළඟම ඖෂධසල් (Pharmacies)' : 'Nearby Pharmacies',
              style: _isSinhala
                  ? AppTheme.sinhalaText(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.getTextPrimary(isDark),
                    )
                  : GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
            ),
            actions: [
              IconButton(
                tooltip: _isSinhala ? 'නැවත සොයන්න' : 'Refresh Location',
                onPressed: _isLoading ? null : _detectLocationAndLoadPharmacies,
                icon: const Icon(Icons.my_location_rounded),
              ),
            ],
          ),
          body: _isLoading
              ? _buildLoadingState(isDark)
              : (_locationResult?.isOk == true)
                  ? _buildPharmaciesContent(isDark, btnColor)
                  : _buildLocationRequiredState(isDark, btnColor),
        );
      },
    );
  }

  Widget _buildLoadingState(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppTheme.getPrimary(isDark)),
            const SizedBox(height: 18),
            Text(
              _isSinhala
                  ? 'ඔබගේ Location එක හඳුනාගෙන ළඟම ඖෂධසල් සොයමින් පවතී...'
                  : 'Detecting your GPS location & finding nearby pharmacies...',
              textAlign: TextAlign.center,
              style: AppTheme.sinhalaText(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.getTextPrimary(isDark),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _isSinhala
                  ? 'මේ සඳහා තත්පර කිහිපයක් ගතවේ'
                  : 'This usually takes only a few seconds',
              style: AppTheme.sinhalaText(
                fontSize: 12.5,
                color: AppTheme.getTextSecondary(isDark),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationRequiredState(bool isDark, Color btnColor) {
    final status = _locationResult?.status ?? LocationLookupStatus.error;

    final String title;
    final String subtitle;
    final String primaryButtonLabel;
    final VoidCallback primaryAction;

    if (status == LocationLookupStatus.serviceDisabled) {
      title = _isSinhala
          ? 'Location (GPS) අක්‍රිය කර ඇත'
          : 'Location (GPS) is Turned Off';
      subtitle = _isSinhala
          ? 'ඔබගේ අහල පහළ ඇති ඖෂධසල් නිවැරදිව පෙන්වීමට කරුණාකර Location (GPS) On කරන්න. Location On කර ආපසු පැමිණි විගස ඖෂධසල් ස්වයංක්‍රීයව පෙන්වයි.'
          : 'Please turn ON your phone Location (GPS) to see pharmacies around you. Once turned on, return here and nearby pharmacies will load automatically.';
      primaryButtonLabel =
          _isSinhala ? 'Location On කරන්න' : 'Turn On Location (GPS)';
      primaryAction = () async {
        _waitingForLocationSettings = true;
        await DeviceLocationService.openLocationSettings();
      };
    } else if (status == LocationLookupStatus.permissionDeniedForever) {
      title = _isSinhala
          ? 'Location අවසරය ලබා දිය යුතුයි'
          : 'Location Permission Required';
      subtitle = _isSinhala
          ? 'ඔබගේ ළඟම ඖෂධසල් සොයාගැනීමට App Settings වෙත ගොස් Location අවසරය "Allow" කරන්න.'
          : 'Location permission was blocked. Please open App Settings and allow Location access to find nearby pharmacies.';
      primaryButtonLabel =
          _isSinhala ? 'App Settings විවෘත කරන්න' : 'Open App Settings';
      primaryAction = () async {
        _waitingForLocationSettings = true;
        await DeviceLocationService.openAppSettings();
      };
    } else if (status == LocationLookupStatus.permissionDenied) {
      title = _isSinhala
          ? 'Location අවසරය අවශ්‍යයි'
          : 'Allow Location Access';
      subtitle = _isSinhala
          ? 'ඔබ සිටින ස්ථානය අනුව අහල පහළ ඖෂධසල් පෙන්වීමට Location අවසරය ලබා දෙන්න.'
          : 'Allow Medi Scan to read your current location so we can display pharmacies near you.';
      primaryButtonLabel =
          _isSinhala ? 'Location අවසරය දෙන්න' : 'Grant Location Permission';
      primaryAction = _detectLocationAndLoadPharmacies;
    } else {
      title = _isSinhala
          ? 'Location සංඥාව ලබාගැනීමට නොහැකි විය'
          : 'Could Not Detect GPS Signal';
      subtitle = _isSinhala
          ? 'කරුණාකර Location On වී ඇත්දැයි පරීක්ෂා කර නැවත උත්සාහ කරන්න, නැතහොත් කෙලින්ම Google Maps විවෘත කරන්න.'
          : 'Make sure GPS/Location is enabled with a clear signal and retry, or open Google Maps directly.';
      primaryButtonLabel = _isSinhala ? 'නැවත උත්සාහ කරන්න' : 'Try Again';
      primaryAction = _detectLocationAndLoadPharmacies;
    }

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: AppTheme.getBlockGradient(isDark),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppTheme.getBorder(isDark)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: btnColor.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  status == LocationLookupStatus.serviceDisabled
                      ? Icons.location_off_rounded
                      : Icons.location_searching_rounded,
                  size: 40,
                  color: btnColor,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTheme.sinhalaText(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.getTextPrimary(isDark),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: AppTheme.sinhalaText(
                  fontSize: 13,
                  color: AppTheme.getTextSecondary(isDark),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: btnColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: primaryAction,
                  icon: const Icon(Icons.gps_fixed_rounded, size: 20),
                  label: Text(
                    primaryButtonLabel,
                    style: AppTheme.sinhalaText(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: btnColor,
                    side: BorderSide(color: btnColor.withValues(alpha: 0.5)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _openGoogleMapsSearch,
                  icon: const Icon(Icons.map_rounded, size: 20),
                  label: Text(
                    _isSinhala
                        ? 'Google Maps කෙලින්ම විවෘත කරන්න'
                        : 'Open Google Maps Directly',
                    style: AppTheme.sinhalaText(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: btnColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPharmaciesContent(bool isDark, Color btnColor) {
    final lat = _locationResult!.latitude!;
    final lng = _locationResult!.longitude!;

    return RefreshIndicator(
      onRefresh: _detectLocationAndLoadPharmacies,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          // 1. Active GPS Location Card + Open Google Maps Button
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: AppTheme.getBlockGradient(isDark),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.getBorder(isDark)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: const Color(0xFF16A34A).withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.my_location_rounded,
                        color: Color(0xFF16A34A),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isSinhala
                                ? 'ඔබ සිටින ස්ථානය (GPS සක්‍රියයි)'
                                : 'Your Live Location (GPS Active)',
                            style: AppTheme.sinhalaText(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF16A34A),
                            ),
                          ),
                          Text(
                            _areaName ??
                                '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}',
                            style: AppTheme.sinhalaText(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.getTextPrimary(isDark),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: btnColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _openGoogleMapsSearch,
                    icon: const Icon(Icons.map_rounded, size: 19),
                    label: Text(
                      _isSinhala
                          ? 'Google Maps හි ළඟම ඖෂධසල් බලන්න'
                          : 'View All Nearby Pharmacies on Google Maps',
                      style: AppTheme.sinhalaText(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // 2. Search Radius Filter Chips (2 km / 5 km / 10 km)
          Row(
            children: [
              Text(
                _isSinhala ? 'සෙවුම් දුර:' : 'Search Radius:',
                style: AppTheme.sinhalaText(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.getTextSecondary(isDark),
                ),
              ),
              const SizedBox(width: 10),
              for (final r in const [2000, 5000, 10000]) ...[
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('${r ~/ 1000} km'),
                    selected: _radiusMeters == r,
                    selectedColor: btnColor.withValues(alpha: 0.18),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _radiusMeters == r
                          ? btnColor
                          : AppTheme.getTextSecondary(isDark),
                    ),
                    onSelected: (selected) {
                      if (!selected || _radiusMeters == r) return;
                      setState(() => _radiusMeters = r);
                      _loadPharmaciesForCoordinates(lat, lng);
                    },
                  ),
                ),
              ],
            ],
          ),

          const SizedBox(height: 12),

          if (_isRefreshingPharmacies) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            ),
          ] else if (_pharmacies.isEmpty) ...[
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.getCard(isDark),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.getBorder(isDark)),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.local_pharmacy_outlined,
                    size: 40,
                    color: btnColor,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _isSinhala
                        ? 'කි.මී. ${_radiusMeters ~/ 1000} ඇතුළත සිතියම්ගත ඖෂධසල් හමු නොවීය'
                        : 'No mapped pharmacies found within ${_radiusMeters ~/ 1000} km',
                    textAlign: TextAlign.center,
                    style: AppTheme.sinhalaText(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.getTextPrimary(isDark),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isSinhala
                        ? 'ඉහත "Google Maps හි ළඟම ඖෂධසල් බලන්න" බොත්තම ඔබා ඔබගේ ස්ථානයේ සියලුම ඖෂධසල් බලන්න.'
                        : 'Tap "View All Nearby Pharmacies on Google Maps" above to see every pharmacy around your location.',
                    textAlign: TextAlign.center,
                    style: AppTheme.sinhalaText(
                      fontSize: 12.5,
                      color: AppTheme.getTextSecondary(isDark),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                _isSinhala
                    ? 'ඔබට ළඟම ඖෂධසල් ${_pharmacies.length}ක් හමු විය (ළඟම සිට පිළිවෙලට):'
                    : 'Found ${_pharmacies.length} nearby pharmacies (nearest first):',
                style: AppTheme.sinhalaText(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.getTextPrimary(isDark),
                ),
              ),
            ),
            ..._pharmacies.map((p) => _buildPharmacyCard(p, isDark, btnColor)),
          ],
        ],
      ),
    );
  }

  Widget _buildPharmacyCard(
    NearbyPharmacy pharmacy,
    bool isDark,
    Color btnColor,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppTheme.getBorder(isDark)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: btnColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.local_pharmacy_rounded,
                    color: btnColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pharmacy.name,
                        style: AppTheme.sinhalaText(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.getTextPrimary(isDark),
                        ),
                      ),
                      if (pharmacy.address != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          pharmacy.address!,
                          style: AppTheme.sinhalaText(
                            fontSize: 12,
                            color: AppTheme.getTextSecondary(isDark),
                          ),
                        ),
                      ],
                      if (pharmacy.openingHours != null) ...[
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 14,
                              color: pharmacy.is24Hours
                                  ? const Color(0xFF16A34A)
                                  : AppTheme.getTextSecondary(isDark),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                pharmacy.openingHours!,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: pharmacy.is24Hours
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  color: pharmacy.is24Hours
                                      ? const Color(0xFF16A34A)
                                      : AppTheme.getTextSecondary(isDark),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF16A34A).withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    pharmacy.formattedDistance(isSinhala: _isSinhala),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF16A34A),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: btnColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => _openDirectionsToPharmacy(pharmacy),
                    icon: const Icon(Icons.directions_rounded, size: 18),
                    label: Text(
                      _isSinhala ? 'මාර්ගය (Directions)' : 'Directions',
                      style: AppTheme.sinhalaText(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                if (pharmacy.phone != null) ...[
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: btnColor,
                      side: BorderSide(color: btnColor.withValues(alpha: 0.5)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => _callPharmacy(pharmacy.phone!),
                    icon: const Icon(Icons.call_rounded, size: 18),
                    label: Text(
                      _isSinhala ? 'අමතන්න' : 'Call',
                      style: AppTheme.sinhalaText(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: btnColor,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
