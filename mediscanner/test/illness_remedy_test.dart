import 'package:flutter_test/flutter_test.dart';
import 'package:mediscanner/data/offline_sinhala_remedies.dart';
import 'package:mediscanner/models/illness_remedy_result.dart';

void main() {
  group('IllnessRemedyResult', () {
    test('parses full bilingual illness details, instant relief & Sinhala remedies', () {
      final json = {
        'isEmergencyCondition': false,
        'severityLevel': 'Mild',
        'sinhala': {
          'illnessName': 'සෙම්ප්‍රතිශ්‍යාව සහ කැස්ස',
          'overview': 'වෛරස් ආසාදනයක් නිසා ඇතිවන සාමාන්‍ය ශ්වසන රෝගී තත්ත්වයකි.',
          'commonCauses': ['වෛරස් ආසාදන', 'සීතල කාලගුණය'],
          'keySymptoms': ['නාසයෙන් සොටු දියර ගැලීම', 'කැස්ස', 'උගුරේ අපහසුව'],
          'instantReliefRemedies': [
            {
              'title': 'උණුසුම් ලුණු වතුරෙන් උගුර සේදීම',
              'method': 'මද උණුසුම් වතුර වීදුරුවකට ලුණු තේ හැඳි භාගයක් දමා උගුර සෝදන්න.',
              'howItHelps': 'උගුරේ ඉදිමුම සහ වේදනාව එවෙලෙම අඩු කරයි.',
            },
          ],
          'sinhalaRemedies': [
            {
              'name': 'කොත්තමල්ලි සහ ඉඟුරු තැම්බුම',
              'ingredients': ['කොත්තමල්ලි ඇට මේස හැඳි 2', 'තලාගත් අමු ඉඟුරු කැබැල්ලක්'],
              'preparationAndUsage': 'වතුර කෝප්ප 2කට දමා විනාඩි 10ක් තම්බා උණුසුම්ව පානය කරන්න.',
              'caution': 'ගැස්ට්‍රයිටිස් ඇති අය ඉඟුරු ප්‍රමාණය අඩු කරන්න.',
            },
          ],
          'helpfulFoods': ['උණුසුම් සුප්', 'කොත්තමල්ලි වතුර'],
          'foodsToAvoid': ['අයිස් වතුර', 'තෙල් අධික ආහාර'],
          'whenToSeeDoctor': ['දින 3කට වඩා තද උණ පැවතීම', 'හුස්ම ගැනීමේ අපහසුව'],
        },
        'english': {
          'illnessName': 'Common Cold & Cough',
          'overview': 'A common mild viral infection of the upper respiratory tract.',
          'commonCauses': ['Viral infection'],
          'keySymptoms': ['Runny nose', 'Cough'],
          'instantReliefRemedies': [
            {
              'title': 'Warm Salt-Water Gargle',
              'method': 'Dissolve 1/2 tsp salt in warm water and gargle for 30 seconds.',
              'howItHelps': 'Soothes throat irritation immediately.',
            },
          ],
          'sinhalaRemedies': [
            {
              'name': 'Koththamalli & Ginger Decoction',
              'ingredients': ['Coriander seeds', 'Fresh ginger'],
              'preparationAndUsage': 'Boil in 2 cups of water for 10 minutes and sip warm.',
              'caution': 'Reduce ginger if you have severe gastritis.',
            },
          ],
          'helpfulFoods': ['Warm soups'],
          'foodsToAvoid': ['Iced drinks'],
          'whenToSeeDoctor': ['High fever over 3 days', 'Breathing difficulty'],
        },
      };

      final result = IllnessRemedyResult.fromJson(json, queryOverride: 'kassa');
      expect(result.isEmergencyCondition, isFalse);
      expect(result.sinhala.illnessName, 'සෙම්ප්‍රතිශ්‍යාව සහ කැස්ස');
      expect(result.sinhala.instantReliefRemedies.length, 1);
      expect(result.sinhala.sinhalaRemedies.first.name, contains('කොත්තමල්ලි'));
      expect(result.english.sinhalaRemedies.first.ingredients.length, 2);

      // Serialization roundtrip
      final restored = IllnessRemedyResult.fromJsonString(result.toJsonString());
      expect(restored.query, 'kassa');
      expect(restored.sinhala.helpfulFoods.first, 'උණුසුම් සුප්');
    });

    test('parses emergency triage flag properly', () {
      final result = IllnessRemedyResult.fromJson({
        'isEmergencyCondition': true,
        'severityLevel': 'Urgent',
        'emergencyAlertSi': 'වහාම 1990 අමතන්න!',
        'emergencyAlertEn': 'Call 1990 immediately!',
        'sinhala': {'illnessName': 'පපුවේ කැක්කුම'},
        'english': {'illnessName': 'Chest Pain'},
      });
      expect(result.isEmergencyCondition, isTrue);
      expect(result.severityLevel, 'Urgent');
      expect(result.emergencyAlertSi, contains('1990'));
    });

    test('OfflineSinhalaRemedies resolves Gastritis and common Sri Lankan conditions', () {
      final gastritis = OfflineSinhalaRemedies.findMatch('ගැස්ට්‍රයිටිස් (Gastritis / Acidity)');
      expect(gastritis, isNotNull);
      expect(gastritis!.sinhala.instantReliefRemedies, isNotEmpty);
      expect(gastritis.sinhala.sinhalaRemedies, isNotEmpty);
      expect(gastritis.english.illnessName, contains('Gastritis'));

      final cold = OfflineSinhalaRemedies.findMatch('kassa');
      expect(cold, isNotNull);
      expect(cold!.sinhala.sinhalaRemedies.first.name, contains('කොත්තමල්ලි'));
    });
  });
}
