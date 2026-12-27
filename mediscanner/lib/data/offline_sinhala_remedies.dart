import '../models/illness_remedy_result.dart';

/// Authentic Sri Lankan offline Illness Guide, Instant Relief & Hela Wedakama
/// knowledge base used as an automatic zero-error fallback when offline or if
/// live network requests temporarily fail.
class OfflineSinhalaRemedies {
  static IllnessRemedyResult? findMatch(String rawQuery) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return null;

    for (final entry in _entries) {
      for (final kw in entry.keywords) {
        if (q.contains(kw)) {
          return entry.build(rawQuery.trim());
        }
      }
    }
    return null;
  }

  static final List<_OfflineRemedyEntry> _entries = [
    // 1. Gastritis / Acidity (ගැස්ට්‍රයිටිස්)
    _OfflineRemedyEntry(
      keywords: [
        'gastritis',
        'acidity',
        'acid',
        'heartburn',
        'ulcer',
        'ගැස්ට්‍රයිටිස්',
        'අම්ලපිත්ත',
        'බඩ දැවිල්ල',
        'gast',
      ],
      build: (query) => IllnessRemedyResult(
        id: 'offline_gastritis',
        query: query,
        timestamp: DateTime.now(),
        isEmergencyCondition: false,
        severityLevel: 'Moderate',
        sinhala: const IllnessLanguageGuide(
          illnessName: 'ගැස්ට්‍රයිටිස් / අම්ලපිත්ත රෝගය',
          overview:
              'ආමාශයේ ඇතුළත සියුම් පටලය ඉදිමීම හෝ ආමාශ අම්ලය අධික ලෙස නිපදවීම නිසා බඩේ දැවිල්ල, වේදනාව සහ පපුව දැවිල්ල ඇතිවන රෝගී තත්ත්වයකි.',
          commonCauses: [
            'නියමිත වේලාවට ආහාර නොගැනීම සහ දිගු වේලාවක් කුසගින්නේ සිටීම',
            'අධික තෙල්, මිරිස්, කුළුබඩු සහිත ආහාර හා කෝපි/තේ අධිකව පානය කිරීම',
            'මානසික ආතතිය (Stress) සහ හිස්බඩ වේදනා නාශක (NSAIDs) පෙති ගැනීම',
          ],
          keySymptoms: [
            'උඩු බඩේ දැවිල්ල, ඇඹරෙන වේදනාව හෝ පපුව දැවිල්ල',
            'උගුරට ඇඹුල් රසක් ඒම, ඔක්කාරය හෝ බඩ පුරවා දැමීම',
            'ආහාර ගත් පසු හෝ කුසගින්නේ සිටින විට වේදනාව වැඩි වීම',
          ],
          instantReliefRemedies: [
            QuickReliefItem(
              title: 'තැඹිලි වතුර හෝ සිසිල් වතුර පානය කිරීම',
              method:
                  'නැවුම් තැඹිලි ගෙඩියක වතුර හෝ සාමාන්‍ය උෂ්ණත්වයේ පිරිසිදු වතුර වීදුරුවක් හෙමින් පානය කරන්න.',
              howItHelps:
                  'ආමාශයේ අධික අම්ල ගතිය එවෙලෙම තනුක කර දැවිල්ල අඩු කරයි.',
            ),
            QuickReliefItem(
              title: 'නැවුම් කෝමාරිකා මදය (Aloe Vera Gel)',
              method:
                  'කෝමාරිකා පත්‍රයක කහ පාට කිරි ගතිය සම්පූර්ණයෙන් සෝදා ඉවත් කර, සුදු මදයෙන් මේස හැඳි 1–2ක් පිරිසිදු වතුර සමඟ පානය කරන්න.',
              howItHelps:
                  'ආමාශ පටලයට සිසිල් ආවරණයක් සපයා ඉක්මන් සහනයක් ගෙන දෙයි.',
            ),
            QuickReliefItem(
              title: 'සූදුරු (Cumin) තැම්බූ වතුර',
              method:
                  'සූදුරු තේ හැන්දක් වතුර කෝප්පයක විනාඩි 5ක් තම්බා නිවුණු පසු පෙරා පානය කරන්න.',
              howItHelps:
                  'බඩ පුරවා දැමීම සහ වාතය එවෙලෙම අඩු කර ආහාර දිරවීම පහසු කරයි.',
            ),
          ],
          sinhalaRemedies: [
            SinhalaRemedyItem(
              name: 'බෙලි මල් සහ ඉරමුසු පානය',
              ingredients: ['වියළි බෙලි මල් මිටක්', 'ඉරමුසු කැබලි කිහිපයක්', 'වතුර කෝප්ප 2'],
              preparationAndUsage:
                  'වතුර කෝප්ප 2කට බෙලි මල් සහ ඉරමුසු දමා විනාඩි 10ක් තම්බා, සීනි නොදමා මද උණුසුම්ව උදේ සහ සවස පානය කරන්න.',
              caution: 'දියවැඩියා රෝගීන් සීනි හෝ හකුරු එක් නොකර පානය කරන්න.',
            ),
            SinhalaRemedyItem(
              name: 'අරළු, බුළු, නෙල්ලි (ත්‍රිඵලා) තැම්බුම',
              ingredients: ['නෙල්ලි කැබලි 3–4', 'අරළු කැබැල්ලක්', 'වතුර කෝප්ප 2'],
              preparationAndUsage:
                  'වතුර කෝප්ප 2කට දමා කෝප්ප 1කට සිඳුවා, ආහාර ගැනීමට පෙර මද උණුසුම්ව පානය කරන්න.',
              caution: 'ගර්භණී මව්වරුන් සහ බඩ එළිය යන අවස්ථාවලදී භාවිතයෙන් වළකින්න.',
            ),
            SinhalaRemedyItem(
              name: 'කිතුල් පිටි කැඳ හෝ රතු කැකුළු බත් කැඳ',
              ingredients: ['කිතුල් පිටි මේස හැඳි 2', 'පොල් කිරි ස්වල්පයක්', 'වතුර කෝප්ප 2'],
              preparationAndUsage:
                  'මද ගින්නේ කැඳ ලෙස සාදා උදේ ආහාරයට හෝ කුසගින්න දැනෙන විට පානය කරන්න.',
              caution: 'අධික සීනි නොදමන්න; උණුසුම් නොව මද උණුසුම්ව ගන්න.',
            ),
          ],
          helpfulFoods: [
            'රතු කැකුළු බත්, පොල් කිරි රහිත සැහැල්ලු එළවළු ව්‍යංජන (වට්ටක්කා, පතෝල, කැරට්)',
            'කෝලිකුට්ටු හෝ ඇඹුල් නැති කෙසෙල්, ගස්ලබු සහ තැඹිලි වතුර',
            'කුඩා ආහාර වේල් නියමිත වේලාවට ගැනීම',
          ],
          foodsToAvoid: [
            'මිරිස්, තෙල් බැදුම්, කෙටි ආහාර (Short eats) සහ අච්චාරු',
            'හිස්බඩ තේ, කෝපි, කාබනීකෘත පැණි බීම සහ මධ්‍යසාර',
            'රාත්‍රී ආහාර ගත් විගස ඇඳේ වැතිරීම (පැය 2ක් ඉන්න)',
          ],
          whenToSeeDoctor: [
            'වමනය සමඟ රුධිරය පිටවීම හෝ කළු පැහැති මළපහ පිටවීම',
            'දින කිහිපයකට වඩා නොනවතින දැඩි බඩේ වේදනාව හෝ බර අඩුවීම',
            'පපුවේ තදබදය, දහඩිය දැමීම හෝ වම් අතට වේදනාව පැතිරීම (වහාම 1990 අමතන්න)',
          ],
        ),
        english: const IllnessLanguageGuide(
          illnessName: 'Gastritis & Acid Reflux',
          overview:
              'Inflammation of the stomach lining or excess stomach acid causing burning upper abdominal pain, bloating, and heartburn.',
          commonCauses: [
            'Skipping meals or staying on an empty stomach for long hours',
            'Excess spicy, oily, fried foods, coffee, or strong tea on an empty stomach',
            'Stress or taking NSAID painkillers (Ibuprofen/Diclofenac) without food',
          ],
          keySymptoms: [
            'Burning or gnawing pain in the upper stomach or chest (heartburn)',
            'Sour regurgitation, nausea, belching, or bloating',
            'Discomfort that worsens when hungry or after spicy/heavy meals',
          ],
          instantReliefRemedies: [
            QuickReliefItem(
              title: 'Fresh King Coconut (Thambili) or Plain Water',
              method:
                  'Sip fresh king coconut water or a glass of room-temperature clean water slowly.',
              howItHelps:
                  'Immediately dilutes excess stomach acid and soothes mucosal burning.',
            ),
            QuickReliefItem(
              title: 'Fresh Aloe Vera Inner Gel',
              method:
                  'Wash away the yellow latex completely and consume 1–2 tbsp of clear inner gel mixed with cool water.',
              howItHelps:
                  'Coats and cools the irritated stomach lining for fast relief.',
            ),
            QuickReliefItem(
              title: 'Cumin Seed (Suduru) Infusion',
              method:
                  'Boil 1 tsp of cumin seeds in 1 cup of water for 5 minutes, cool slightly, strain, and sip.',
              howItHelps:
                  'Quickly eases trapped gas, bloating, and acid indigestion.',
            ),
          ],
          sinhalaRemedies: [
            SinhalaRemedyItem(
              name: 'Beli Mal & Iramusu Herbal Drink',
              ingredients: ['Dried Beli flowers', 'Iramusu roots', '2 cups water'],
              preparationAndUsage:
                  'Simmer in 2 cups of water for 10 minutes, strain, and drink lukewarm morning and evening without sugar.',
              caution: 'Avoid adding sugar or jaggery if you have diabetes.',
            ),
            SinhalaRemedyItem(
              name: 'Nelli & Aralu (Triphala) Decoction',
              ingredients: ['3–4 dried Nelli pieces', '1 Aralu piece', '2 cups water'],
              preparationAndUsage:
                  'Boil down to 1 cup and sip lukewarm before meals to balance stomach acidity.',
              caution: 'Avoid during pregnancy or if experiencing loose stools.',
            ),
            SinhalaRemedyItem(
              name: 'Kithul Flour Porridge (Kithul Piti Kanda)',
              ingredients: ['2 tbsp Kithul flour', 'Light coconut milk', '2 cups water'],
              preparationAndUsage:
                  'Cook on low heat into a smooth cooling porridge and take lukewarm.',
              caution: 'Keep sugar minimal or omit completely.',
            ),
          ],
          helpfulFoods: [
            'Red rice with mild non-spicy vegetables (pumpkin, snake gourd, carrot)',
            'Ripe papaya, non-acidic bananas, oats, and king coconut water',
            'Small, regular meals eaten on time',
          ],
          foodsToAvoid: [
            'Chili, deep-fried snacks, short eats, pickles, and very sour foods',
            'Tea, coffee, fizzy drinks, and alcohol on an empty stomach',
            'Lying flat immediately after dinner (wait at least 2 hours)',
          ],
          whenToSeeDoctor: [
            'Vomiting blood or passing black, tarry stools',
            'Severe persistent upper abdominal pain lasting several days or weight loss',
            'Chest tightness, sweating, or pain spreading to the arm/jaw (call 1990 immediately)',
          ],
        ),
        medicalDisclaimer:
            'මෙම තොරතුරු සාමාන්‍ය සෞඛ්‍ය අවබෝධය සහ ප්‍රථමාධාර සහාය සඳහා පමණි. රෝග ලක්ෂණ පවතී නම් වෛද්‍යවරයෙකු හමුවන්න.',
      ),
    ),

    // 2. Headache (හිසරදය)
    _OfflineRemedyEntry(
      keywords: ['headache', 'migraine', 'හිසරදය', 'ඉරුවාරදය', 'hisaradaya', 'oluwa'],
      build: (query) => IllnessRemedyResult(
        id: 'offline_headache',
        query: query,
        timestamp: DateTime.now(),
        isEmergencyCondition: false,
        severityLevel: 'Mild',
        sinhala: const IllnessLanguageGuide(
          illnessName: 'හිසරදය (Headache)',
          overview:
              'මානසික ආතතිය, නින්ද මදිකම, විජලනය, හෝ ඇස් වෙහෙස වීම නිසා හිසේ හෝ නළල ප්‍රදේශයේ ඇතිවන වේදනාවකි.',
          commonCauses: [
            'වතුර අඩුවෙන් පානය කිරීම (විජලනය) සහ ආහාර වේල් මඟ හැරීම',
            'නින්ද අඩු වීම, මානසික ආතතිය හා දිගු වේලාවක් තිර දෙස බලා සිටීම',
            'අධික අව්වට නිරාවරණය වීම හෝ පීනස (Sinus) තත්ත්වය',
          ],
          keySymptoms: [
            'නළල, හිස දෙපස හෝ හිස පිටුපස තද වේදනාව හෝ බර ගතිය',
            'ආලෝකයට හෝ ශබ්දයට සංවේදී වීම (ඉරුවාරදයේදී)',
          ],
          instantReliefRemedies: [
            QuickReliefItem(
              title: 'පිරිසිදු වතුර වීදුරු 1–2ක් පානය සහ අඳුරු ස්ථානයක විවේකය',
              method:
                  'පිරිසිදු වතුර වීදුරු 1–2ක් බී, දුරකථන/පරිගණක තිර වලින් ඉවත් වී මිනිත්තු 15–20ක් ඇස් පියාගෙන විවේක ගන්න.',
              howItHelps: 'විජලනය සහ ඇස් වෙහෙස නිසා ඇති වූ හිසරදය එවෙලෙම අඩු කරයි.',
            ),
            QuickReliefItem(
              title: 'සිසිල් තෙත් රෙදි කැබැල්ලක් නළලේ තැබීම',
              method:
                  'පිරිසිදු සිසිල් වතුරේ පෙඟවූ රෙදි කැබැල්ලක් නළල මත විනාඩි 10–15ක් තබන්න.',
              howItHelps: 'රුධිර නාල සන්සුන් කර වේදනාව ඉක්මනින් සමනය කරයි.',
            ),
          ],
          sinhalaRemedies: [
            SinhalaRemedyItem(
              name: 'අමු ඉඟුරු සහ කොත්තමල්ලි උණුසුම් පානය',
              ingredients: ['තලාගත් අමු ඉඟුරු කැබැල්ලක්', 'කොත්තමල්ලි මේස හැන්දක්', 'වතුර කෝප්ප 1.5'],
              preparationAndUsage:
                  'විනාඩි 8–10ක් තම්බා පෙරා මද උණුසුම්ව පානය කරන්න.',
              caution: 'ගැස්ට්‍රයිටිස් ඇති අය ඉඟුරු ප්‍රමාණය අඩු කරන්න.',
            ),
            SinhalaRemedyItem(
              name: 'සිද්ධාලේප හෝ දෙහි කොළ තලා නළලේ ආලේප කිරීම',
              ingredients: ['සාම්ප්‍රදායික ඖෂධීය බාම් (සිද්ධාලේප) හෝ නැවුම් දෙහි කොළ'],
              preparationAndUsage:
                  'නළල දෙපස (කන්පෙති අසල) ඉතා මෘදුව රවුමට සම්බාහනය කරන්න.',
              caution: 'ඇස් අසල ආලේප කිරීමෙන් වළකින්න; කුඩා ළමුන්ට භාවිත නොකරන්න.',
            ),
          ],
          helpfulFoods: ['පිරිසිදු වතුර, තැඹිලි සහ සැහැල්ලු ආහාර'],
          foodsToAvoid: ['කුසගින්නේ සිටීම, අධික කැෆේන් සහ අධික ලුණු සහිත ආහාර'],
          whenToSeeDoctor: [
            'හදිසියේම ඇතිවන ඉතා දරුණු හිසරදය ("ජීවිතයේ දරුණුම හිසරදය")',
            'හිසරදය සමඟ තද උණ, බෙල්ල තද වීම, වමනය, පෙනීම බොඳ වීම හෝ අතපය පණ නැති වීම',
          ],
        ),
        english: const IllnessLanguageGuide(
          illnessName: 'Headache',
          overview:
              'Pain or pressure in the forehead, temples, or back of the head commonly triggered by dehydration, stress, eye strain, or lack of sleep.',
          commonCauses: [
            'Dehydration and skipped meals',
            'Poor sleep, stress, or prolonged screen exposure',
            'Hot sun exposure or sinus congestion',
          ],
          keySymptoms: [
            'Throbbing, tight, or aching pain across the forehead or temples',
            'Sensitivity to bright light or noise (in migraines)',
          ],
          instantReliefRemedies: [
            QuickReliefItem(
              title: 'Hydrate & Rest in a Quiet Dim Room',
              method:
                  'Drink 1–2 glasses of plain water, step away from screens, and rest with eyes closed for 15–20 minutes.',
              howItHelps: 'Rapidly relieves dehydration and eye-strain headaches.',
            ),
            QuickReliefItem(
              title: 'Cool Damp Cloth Compress',
              method: 'Place a cool damp cloth across the forehead for 10–15 minutes.',
              howItHelps: 'Calms dilated blood vessels and eases throbbing pain.',
            ),
          ],
          sinhalaRemedies: [
            SinhalaRemedyItem(
              name: 'Fresh Ginger & Coriander Warm Brew',
              ingredients: ['Crushed fresh ginger', '1 tbsp coriander seeds', '1.5 cups water'],
              preparationAndUsage: 'Boil for 8–10 minutes, strain, and sip warm.',
              caution: 'Use less ginger if you have gastritis.',
            ),
            SinhalaRemedyItem(
              name: 'Traditional Herbal Balm Temple Massage',
              ingredients: ['Authentic Sri Lankan herbal balm (e.g. Siddhalepa)'],
              preparationAndUsage: 'Gently massage a small amount onto the temples.',
              caution: 'Keep strictly away from eyes and young children.',
            ),
          ],
          helpfulFoods: ['Plain water, king coconut water, balanced regular meals'],
          foodsToAvoid: ['Skipping meals, excess caffeine, very salty processed foods'],
          whenToSeeDoctor: [
            'Sudden severe "thunderclap" headache',
            'Headache with high fever, stiff neck, blurred vision, confusion, or limb weakness',
          ],
        ),
        medicalDisclaimer:
            'මෙම තොරතුරු සාමාන්‍ය සෞඛ්‍ය අවබෝධය සඳහා පමණි. රෝග ලක්ෂණ පවතී නම් වෛද්‍යවරයෙකු හමුවන්න.',
      ),
    ),

    // 3. Cold & Cough (සෙම්ප්‍රතිශ්‍යාව සහ කැස්ස)
    _OfflineRemedyEntry(
      keywords: [
        'cold',
        'cough',
        'flu',
        'sore throat',
        'throat',
        'sinus',
        'peenasa',
        'සෙම්ප්‍රතිශ්‍යාව',
        'කැස්ස',
        'උගුරේ',
        'පීනස',
        'kassa',
        'hembirissawa',
      ],
      build: (query) => IllnessRemedyResult(
        id: 'offline_cold_cough',
        query: query,
        timestamp: DateTime.now(),
        isEmergencyCondition: false,
        severityLevel: 'Mild',
        sinhala: const IllnessLanguageGuide(
          illnessName: 'සෙම්ප්‍රතිශ්‍යාව, කැස්ස සහ උගුරේ අමාරුව',
          overview:
              'වෛරස් ආසාදන හෝ කාලගුණික වෙනස්වීම් නිසා ශ්වසන මාර්ගයේ ඇතිවන සාමාන්‍ය සෙම, කැස්ස සහ උගුර රිදීමේ තත්ත්වයකි.',
          commonCauses: [
            'වෛරස් ආසාදන සහ සීතල / දූවිලි පරිසරයට නිරාවරණය වීම',
            'ප්‍රතිශක්තිය අඩු වීම සහ සීතල පාන වර්ග වැඩිපුර ගැනීම',
          ],
          keySymptoms: [
            'නාසය අවහිර වීම, කිවිසුම් යාම සහ සොටු දියර ගැලීම',
            'උගුර කැසීම, රිදීම සහ වියළි හෝ සෙම සහිත කැස්ස',
          ],
          instantReliefRemedies: [
            QuickReliefItem(
              title: 'උණුසුම් ලුණු වතුරෙන් උගුර සේදීම',
              method:
                  'මද උණුසුම් වතුර වීදුරුවකට ලුණු තේ හැඳි භාගයක් දමා තත්පර 30ක් උගුර සෝදා ඉවත දමන්න.',
              howItHelps: 'උගුරේ ඉදිමුම, කැසීම සහ වේදනාව එවෙලෙම අඩු කරයි.',
            ),
            QuickReliefItem(
              title: 'හුමාලය ඇල්ලීම (Steam Inhalation)',
              method:
                  'උණු වතුර භාජනයකට දෙහි කොළ හෝ කොත්තමල්ලි ස්වල්පයක් දමා තුවායකින් හිස වසා විනාඩි 5–10ක් හුමාලය ආශ්වාස කරන්න.',
              howItHelps: 'හිරවුණු නාසය සහ පීනස එවෙලෙම නිදහස් කර හුස්ම ගැනීම පහසු කරයි.',
            ),
          ],
          sinhalaRemedies: [
            SinhalaRemedyItem(
              name: 'කොත්තමල්ලි සහ අමු ඉඟුරු තැම්බුම',
              ingredients: ['කොත්තමල්ලි මේස හැඳි 2', 'තලාගත් අමු ඉඟුරු', 'සුදුළූණු බික් 2', 'වතුර කෝප්ප 2'],
              preparationAndUsage:
                  'සියල්ල වතුර කෝප්ප 2කට දමා විනාඩි 10–12ක් තම්බා උණුසුම්ව පානය කරන්න.',
              caution: 'ගැස්ට්‍රයිටිස් ඇත්නම් ඉඟුරු ප්‍රමාණය අඩු කරන්න.',
            ),
            SinhalaRemedyItem(
              name: 'පස්පංගුව තැම්බුම',
              ingredients: ['වෙනිවැල්ගැට, ඉඟුරු, කොත්තමල්ලි, පත්පාඩගම්, කටුවැල්බටු (පස්පංගුව පැකට්ටුවක්)'],
              preparationAndUsage:
                  'වතුර කෝප්ප 3කට දමා කෝප්ප 1.5ට සිඳුවා උදේ සහ රාත්‍රී උණුසුම්ව පානය කරන්න.',
              caution: 'ගර්භණී මව්වරුන් වෛද්‍ය උපදෙස් මත පමණක් ගන්න.',
            ),
            SinhalaRemedyItem(
              name: 'පිරිසිදු මී පැණි සහ දෙහි යුෂ බිංදු කිහිපයක්',
              ingredients: ['පිරිසිදු මී පැණි තේ හැන්දක්', 'දෙහි යුෂ බිංදු 3–4', 'උණුසුම් වතුර'],
              preparationAndUsage: 'මද උණුසුම් වතුර සමඟ මිශ්‍ර කර සෙමෙන් පානය කරන්න.',
              caution: 'වයස අවුරුදු 1ට අඩු බිළිඳුන්ට කිසිවිටෙකත් මී පැණි නොදෙන්න!',
            ),
          ],
          helpfulFoods: ['උණුසුම් එළවළු සුප්, කොත්තමල්ලි, උණු වතුර සහ සුදුළූණු සහිත ආහාර'],
          foodsToAvoid: ['අයිස් වතුර, අයිස්ක්‍රීම්, යෝගට් සහ රාත්‍රී සීතල පලතුරු'],
          whenToSeeDoctor: [
            'හුස්ම ගැනීමේ අපහසුව, පපුවේ සද්දය (Wheezing) හෝ පපුවේ වේදනාව',
            'දින 3කට වඩා තද උණ පැවතීම හෝ සති 2කට වඩා කැස්ස පැවතීම',
          ],
        ),
        english: const IllnessLanguageGuide(
          illnessName: 'Cold, Cough & Sore Throat',
          overview:
              'Common mild upper respiratory viral irritation causing nasal congestion, throat soreness, and cough.',
          commonCauses: [
            'Seasonal viral infections and cold/dust exposure',
            'Lowered immunity or cold beverages',
          ],
          keySymptoms: [
            'Blocked or runny nose, sneezing',
            'Scratchy sore throat and dry or productive cough',
          ],
          instantReliefRemedies: [
            QuickReliefItem(
              title: 'Warm Salt-Water Gargle',
              method: 'Dissolve 1/2 tsp salt in warm water and gargle for 30 seconds.',
              howItHelps: 'Immediately reduces throat swelling and irritation.',
            ),
            QuickReliefItem(
              title: 'Herbal Steam Inhalation',
              method:
                  'Inhale warm steam over hot water infused with lime leaves or coriander seeds for 5–10 minutes.',
              howItHelps: 'Clears blocked nasal passages and sinus pressure immediately.',
            ),
          ],
          sinhalaRemedies: [
            SinhalaRemedyItem(
              name: 'Koththamalli & Fresh Ginger Decoction',
              ingredients: ['2 tbsp coriander seeds', 'Crushed fresh ginger', '2 garlic cloves'],
              preparationAndUsage: 'Boil in 2 cups of water for 10 minutes and sip warm.',
              caution: 'Reduce ginger if you suffer from gastritis.',
            ),
            SinhalaRemedyItem(
              name: 'Traditional Paspanguwa Brew',
              ingredients: ['Sri Lankan Paspanguwa herbal pack', '3 cups water'],
              preparationAndUsage: 'Simmer down to 1.5 cups and drink warm morning and night.',
              caution: 'Consult a doctor before using during pregnancy.',
            ),
            SinhalaRemedyItem(
              name: 'Pure Honey & Warm Water with Lime',
              ingredients: ['1 tsp pure bee honey', 'Few drops fresh lime', 'Warm water'],
              preparationAndUsage: 'Mix in warm (not boiling) water and sip slowly to calm cough.',
              caution: 'NEVER give honey to infants under 1 year old.',
            ),
          ],
          helpfulFoods: ['Warm soups, warm water, herbal infusions, steamed light meals'],
          foodsToAvoid: ['Ice-cold drinks, ice cream, deep-fried oily snacks'],
          whenToSeeDoctor: [
            'Shortness of breath, chest pain, or wheezing',
            'High fever lasting more than 3 days or cough lasting over 2 weeks',
          ],
        ),
        medicalDisclaimer:
            'මෙම තොරතුරු සාමාන්‍ය සෞඛ්‍ය අවබෝධය සඳහා පමණි. රෝග ලක්ෂණ පවතී නම් වෛද්‍යවරයෙකු හමුවන්න.',
      ),
    ),

    // 4. Toothache (දත් කැක්කුම)
    _OfflineRemedyEntry(
      keywords: ['tooth', 'dental', 'දත්', 'dath', 'gum', 'විදුරුමස්'],
      build: (query) => IllnessRemedyResult(
        id: 'offline_toothache',
        query: query,
        timestamp: DateTime.now(),
        isEmergencyCondition: false,
        severityLevel: 'Moderate',
        sinhala: const IllnessLanguageGuide(
          illnessName: 'දත් කැක්කුම (Toothache)',
          overview:
              'දත් දිරා යාම, විදුරුමස් ඉදිමීම හෝ දත් මුල ආසාදනය වීම නිසා ඇතිවන තියුණු වේදනාවකි.',
          commonCauses: ['දත් දිරා යාම (Cavities)', 'විදුරුමස් ආසාදනය හෝ දත් අතර ආහාර හිරවීම'],
          keySymptoms: ['දතේ තද කැක්කුම', 'සීතල හෝ උණුසුම් දේ ගත් විට දත හිරිවැටීම', 'කම්මුල හෝ විදුරුමස් ඉදිමීම'],
          instantReliefRemedies: [
            QuickReliefItem(
              title: 'කරාබු නැටි (Clove) හෝ කරාබු නැටි තෙල් තැබීම',
              method:
                  'පිරිසිදු කරාබු නැට්ටක් සෙමෙන් හපා වේදනා ඇති දත අසල තබන්න, නැතහොත් පුළුන් කැබැල්ලකට කරාබු නැටි තෙල් බිංදුවක් තබා දතේ ආලේප කරන්න.',
              howItHelps: 'කරාබු නැටිවල ඇති Eugenol මඟින් එවෙලෙම ස්වභාවික හිරිවැටීමක් ලබා දී වේදනාව අඩු කරයි.',
            ),
            QuickReliefItem(
              title: 'උණුසුම් ලුණු වතුරෙන් කට සේදීම',
              method: 'මද උණුසුම් වතුර වීදුරුවකට ලුණු තේ හැඳි 1/2ක් දමා තත්පර 30ක් කට සෝදන්න.',
              howItHelps: 'බැක්ටීරියා හා විදුරුමස් ඉදිමුම එවෙලෙම අඩු කරයි.',
            ),
          ],
          sinhalaRemedies: [
            SinhalaRemedyItem(
              name: 'පේර කොළ තැම්බූ වතුරෙන් කට සේදීම',
              ingredients: ['නැවුම් පේර කොළ 4–5', 'ලුණු ස්වල්පයක්', 'වතුර කෝප්ප 1.5'],
              preparationAndUsage: 'විනාඩි 10ක් තම්බා මද උණුසුම්ව කට සේදීම සිදු කරන්න (ගිලින්න එපා).',
              caution: 'මෙය තාවකාලික සහනයක් පමණි; දත දිරා ඇත්නම් දන්ත වෛද්‍ය ප්‍රතිකාර අත්‍යවශ්‍යයි.',
            ),
          ],
          helpfulFoods: ['මෘදු උණුසුම් ආහාර, සුප් සහ කැඳ'],
          foodsToAvoid: ['අධික පැණි රස, අයිස් සහ තදට හපන ආහාර'],
          whenToSeeDoctor: [
            'මුහුණ හෝ කම්මුල ඉදිමීම සහ උණ ඇති වීම',
            'දින 1–2කට වඩා දත් කැක්කුම පැවතීම (දන්ත වෛද්‍යවරයෙකු හමුවන්න)',
          ],
        ),
        english: const IllnessLanguageGuide(
          illnessName: 'Toothache',
          overview: 'Sharp or throbbing dental pain due to tooth decay, gum inflammation, or nerve irritation.',
          commonCauses: ['Tooth cavities / decay', 'Gum infection or trapped food particles'],
          keySymptoms: ['Throbbing tooth pain', 'Sensitivity to hot/cold', 'Swollen gums or cheek'],
          instantReliefRemedies: [
            QuickReliefItem(
              title: 'Clove (Karabu Nati) or Clove Oil Dab',
              method: 'Gently hold a clean clove near the aching tooth or dab 1 drop of clove oil on a tiny cotton swab onto the tooth.',
              howItHelps: 'Natural eugenol numbs pain receptors rapidly for quick relief.',
            ),
            QuickReliefItem(
              title: 'Warm Salt-Water Rinse',
              method: 'Swish 1/2 tsp salt in warm water around the mouth for 30 seconds and spit out.',
              howItHelps: 'Cleans debris and calms swollen gums immediately.',
            ),
          ],
          sinhalaRemedies: [
            SinhalaRemedyItem(
              name: 'Guava Leaf (Pera Kola) Mouth Rinse',
              ingredients: ['4–5 fresh guava leaves', 'Pinch of salt', '1.5 cups water'],
              preparationAndUsage: 'Boil for 10 minutes, cool until lukewarm, and rinse mouth thoroughly (do not swallow).',
              caution: 'Temporary relief only — visit a dentist for cavity treatment.',
            ),
          ],
          helpfulFoods: ['Soft lukewarm meals, soups, porridge'],
          foodsToAvoid: ['Very sugary, icy-cold, or hard crunchy foods'],
          whenToSeeDoctor: [
            'Facial/cheek swelling or fever',
            'Pain lasting more than 1–2 days (see a dentist promptly)',
          ],
        ),
        medicalDisclaimer:
            'දත් දිරා යාමකදී ස්ථිර සුවය සඳහා සුදුසුකම් ලත් දන්ත වෛද්‍යවරයෙකු හමුවන්න.',
      ),
    ),

    // 5. Fever (උණ)
    _OfflineRemedyEntry(
      keywords: ['fever', 'temperature', 'උණ', 'una'],
      build: (query) => IllnessRemedyResult(
        id: 'offline_fever',
        query: query,
        timestamp: DateTime.now(),
        isEmergencyCondition: false,
        severityLevel: 'Moderate',
        sinhala: const IllnessLanguageGuide(
          illnessName: 'සාමාන්‍ය උණ (Mild Fever)',
          overview:
              'වෛරස් හෝ බැක්ටීරියා ආසාදනයකට ශරීරය දක්වන ස්වභාවික ප්‍රතිචාරයක් ලෙස ශරීර උෂ්ණත්වය ඉහළ යාමයි.',
          commonCauses: ['වෛරස් උණ, සෙම්ප්‍රතිශ්‍යාව හෝ මදුරුවන්ගෙන් බෝවන උණ (ඩෙංගු)'],
          keySymptoms: ['ඇඟ රත් වීම, ඇඟපත වේදනාව, සීතල දැනීම සහ වෙහෙස'],
          instantReliefRemedies: [
            QuickReliefItem(
              title: 'ඇල් වතුරෙන් ඇඟ තෙත මාත්තු කිරීම (Tepid Sponging)',
              method: 'සාමාන්‍ය ඇල් වතුරේ පෙඟවූ රෙදි කැබැල්ලකින් නළල, කිහිලි සහ අත්පා මෘදුව පිස දමන්න (අයිස් වතුර එපා).',
              howItHelps: 'ශරීරයේ අධික උෂ්ණත්වය ආරක්ෂිතව පහළ දමයි.',
            ),
            QuickReliefItem(
              title: 'දියර වර්ග වැඩිපුර පානය සහ විවේකය',
              method: 'තැඹිලි, ජීවනී (ORS), පිරිසිදු වතුර සහ බත් කැඳ නිතර පානය කරන්න.',
              howItHelps: 'උණ නිසා ඇතිවන විජලනය වළක්වා ශරීරය ශක්තිමත් කරයි.',
            ),
          ],
          sinhalaRemedies: [
            SinhalaRemedyItem(
              name: 'කොත්තමල්ලි සහ වෙනිවැල්ගැට තැම්බුම',
              ingredients: ['කොත්තමල්ලි මේස හැඳි 2', 'වෙනිවැල්ගැට කැබලි 2', 'වතුර කෝප්ප 2'],
              preparationAndUsage: 'විනාඩි 10ක් තම්බා මද උණුසුම්ව පානය කරන්න.',
              caution: 'ඩෙංගු සැකයක් ඇත්නම් NSAIDs (Ibuprofen/Diclofenac) පෙති කිසිවිටෙකත් නොගන්න!',
            ),
          ],
          helpfulFoods: ['තැඹිලි, ජීවනී (ORS), කැඳ, සුප් සහ පිරිසිදු වතුර'],
          foodsToAvoid: ['තෙල් අධික ආහාර, වේදනා නාශක (NSAIDs) වෛද්‍ය උපදෙස් නොමැතිව ගැනීම'],
          whenToSeeDoctor: [
            'දින 2කට වඩා උණ පැවතීම (ඩෙංගු රුධිර පරීක්ෂාව අත්‍යවශ්‍යයි!)',
            'තද බඩේ වේදනාව, නොනවතින වමනය, ක්ලාන්තය හෝ රුධිර වහනය',
          ],
        ),
        english: const IllnessLanguageGuide(
          illnessName: 'Mild Fever',
          overview: 'Elevated body temperature as the immune system fights viral or bacterial infection.',
          commonCauses: ['Viral flu, respiratory infections, or mosquito-borne fever (Dengue)'],
          keySymptoms: ['Warm body, chills, body aches, fatigue'],
          instantReliefRemedies: [
            QuickReliefItem(
              title: 'Tepid Water Sponging',
              method: 'Gently wipe forehead, underarms, and limbs with a lukewarm/room-temperature damp cloth (never ice water).',
              howItHelps: 'Safely lowers body temperature.',
            ),
            QuickReliefItem(
              title: 'Frequent Hydration & Rest',
              method: 'Drink king coconut water, ORS (Jeevani), clean water, and warm rice porridge.',
              howItHelps: 'Prevents dehydration and supports faster recovery.',
            ),
          ],
          sinhalaRemedies: [
            SinhalaRemedyItem(
              name: 'Koththamalli & Veniwelgata Decoction',
              ingredients: ['2 tbsp coriander seeds', '2 pieces Veniwelgata', '2 cups water'],
              preparationAndUsage: 'Boil for 10 minutes and sip warm.',
              caution: 'NEVER take NSAIDs (Ibuprofen/Diclofenac/Aspirin) for fever in Sri Lanka due to Dengue bleeding risk.',
            ),
          ],
          helpfulFoods: ['King coconut, ORS, kanji/porridge, warm clear soups'],
          foodsToAvoid: ['Oily fried foods and self-medicated NSAID painkillers'],
          whenToSeeDoctor: [
            'Fever lasting more than 2 days (get a Dengue blood test!)',
            'Severe abdominal pain, persistent vomiting, dizziness, or bleeding',
          ],
        ),
        medicalDisclaimer:
            'ශ්‍රී ලංකාවේ දින 2කට වැඩි ඕනෑම උණකදී ඩෙංගු පරීක්ෂාවක් සඳහා වෛද්‍යවරයෙකු හමුවන්න.',
      ),
    ),

    // 6. Stomach Pain / Indigestion (බඩේ අමාරුව)
    _OfflineRemedyEntry(
      keywords: ['stomach', 'indigestion', 'diarrhea', 'bloating', 'බඩේ', 'අජීර්ණ', 'bade'],
      build: (query) => IllnessRemedyResult(
        id: 'offline_stomach',
        query: query,
        timestamp: DateTime.now(),
        isEmergencyCondition: false,
        severityLevel: 'Mild',
        sinhala: const IllnessLanguageGuide(
          illnessName: 'බඩේ අමාරුව සහ අජීර්ණය',
          overview: 'ආහාර දිරවීමේ අපහසුතා, බඩේ වාතය හෝ ආහාර විෂ වීම නිසා ඇතිවන උදර වේදනාවයි.',
          commonCauses: ['අපිරිසිදු හෝ තෙල් අධික ආහාර', 'ආහාර දිරවීම ප්‍රමාද වීම සහ වාතය'],
          keySymptoms: ['බඩ ඇඹරීම, බඩ පුරවා දැමීම, ඔක්කාරය'],
          instantReliefRemedies: [
            QuickReliefItem(
              title: 'අමු ඉඟුරු සහ සූදුරු උණුසුම් තැම්බුම',
              method: 'සූදුරු තේ හැන්දක් සහ ඉඟුරු පෙති 2ක් වතුර කෝප්පයක විනාඩි 5ක් තම්බා උණුසුම්ව පානය කරන්න.',
              howItHelps: 'බඩේ වාතය හා කැක්කුම ඉක්මනින් අඩු කරයි.',
            ),
            QuickReliefItem(
              title: 'ජීවනී (ORS) හෝ තැඹිලි පානය',
              method: 'බඩ එළිය යන්නේ නම් කුඩා ප්‍රමාණවලින් නිතර ජීවනී හෝ තැඹිලි පානය කරන්න.',
              howItHelps: 'ලවණ සහ ජලය නැවත ලබා දී විජලනය වළක්වයි.',
            ),
          ],
          sinhalaRemedies: [
            SinhalaRemedyItem(
              name: 'බෙලි ගැට / බෙලි මද පානය හෝ කරපිංචා කැඳ',
              ingredients: ['නැවුම් කරපිංචා කොළ', 'සුදුළූණු බික් 1', 'රතු කැකුළු බත් ස්වල්පයක්'],
              preparationAndUsage: 'සැහැල්ලු කැඳ ලෙස සාදා උණුසුම්ව පානය කරන්න.',
              caution: 'තද වේදනාව හෝ උණ ඇත්නම් වෛද්‍ය උපදෙස් ලබා ගන්න.',
            ),
          ],
          helpfulFoods: ['බත් කැඳ, තැම්බූ අල, කෙසෙල් සහ තැඹිලි'],
          foodsToAvoid: ['තෙල් බැදුම්, කිරි නිෂ්පාදන සහ කුළුබඩු අධික ආහාර'],
          whenToSeeDoctor: [
            'දකුණු යටි බඩේ දැඩි වේදනාව හෝ නොනවතින වමනය',
            'මළපහ සමඟ රුධිරය පිටවීම හෝ තද උණ',
          ],
        ),
        english: const IllnessLanguageGuide(
          illnessName: 'Stomach Pain & Indigestion',
          overview: 'Abdominal cramping, bloating, or upset stomach caused by gas, indigestion, or mild food intolerance.',
          commonCauses: ['Heavy/oily or contaminated food', 'Gas buildup and delayed digestion'],
          keySymptoms: ['Cramping, bloating, mild nausea'],
          instantReliefRemedies: [
            QuickReliefItem(
              title: 'Warm Ginger & Cumin Infusion',
              method: 'Simmer 1 tsp cumin seeds + 2 ginger slices in 1 cup water for 5 minutes and sip warm.',
              howItHelps: 'Relieves trapped gas and stomach spasms quickly.',
            ),
            QuickReliefItem(
              title: 'ORS (Jeevani) or King Coconut',
              method: 'Sip small amounts frequently if accompanied by loose stools.',
              howItHelps: 'Restores essential salts and prevents dehydration.',
            ),
          ],
          sinhalaRemedies: [
            SinhalaRemedyItem(
              name: 'Karapincha (Curry Leaf) & Red Rice Kanji',
              ingredients: ['Fresh curry leaves', '1 garlic clove', 'Small portion red rice'],
              preparationAndUsage: 'Prepare a light soothing herbal porridge and consume warm.',
              caution: 'Seek medical care if pain is sharp or worsening.',
            ),
          ],
          helpfulFoods: ['Plain rice porridge, bananas, boiled potato, king coconut'],
          foodsToAvoid: ['Fried oily food, dairy, heavy chili/spices'],
          whenToSeeDoctor: [
            'Severe lower-right abdominal pain or persistent vomiting',
            'Blood in stool or high fever',
          ],
        ),
        medicalDisclaimer:
            'මෙම තොරතුරු සාමාන්‍ය ප්‍රථමාධාර සඳහා පමණි. තද වේදනාවකදී වහාම වෛද්‍යවරයෙකු හමුවන්න.',
      ),
    ),

    // 7. Joint & Back Pain (හන්දි / කොන්දේ කැක්කුම)
    _OfflineRemedyEntry(
      keywords: ['joint', 'knee', 'back', 'muscle', 'හන්දි', 'කොන්දේ', 'handi', 'konde'],
      build: (query) => IllnessRemedyResult(
        id: 'offline_joint_back',
        query: query,
        timestamp: DateTime.now(),
        isEmergencyCondition: false,
        severityLevel: 'Mild',
        sinhala: const IllnessLanguageGuide(
          illnessName: 'හන්දි සහ කොන්දේ කැක්කුම',
          overview: 'මාංශ පේශි ඇදීම, වැරදි ඉරියව්, හෝ වයස්ගත වීමත් සමඟ සන්ධි ගෙවී යාම නිසා ඇතිවන වේදනාවකි.',
          commonCauses: ['දිගු වේලාවක් වැරදි ඉරියව්වෙන් වාඩි වී සිටීම', 'බර ඉසිලීම සහ සන්ධි ඉදිමීම'],
          keySymptoms: ['දණහිස්, කොන්ද හෝ උරහිස් වේදනාව සහ තද ගතිය'],
          instantReliefRemedies: [
            QuickReliefItem(
              title: 'උණුසුම් තැවීම (Warm Compress)',
              method: 'උණු වතුර බෝතලයක් හෝ උණුසුම් තුවායක් වේදනා ඇති ස්ථානයේ විනාඩි 15ක් තබන්න.',
              howItHelps: 'රුධිර සංසරණය වැඩි කර තද වූ මාංශ පේශි ලිහිල් කරයි.',
            ),
          ],
          sinhalaRemedies: [
            SinhalaRemedyItem(
              name: 'පාවට්ටා / නික කොළ තැවිල්ල සහ සාම්ප්‍රදායික තෙල් ආලේපය',
              ingredients: ['නික කොළ හෝ පාවට්ටා කොළ', 'සාම්ප්‍රදායික සන්ධි තෙල් (උදා: පිණ්ඩ තෙල් / මහානාරායන තෙල්)'],
              preparationAndUsage: 'තෙල් ස්වල්පයක් මද උණුසුම් කර මෘදුව ආලේප කර උණුසුම්ව තවන්න.',
              caution: 'සන්ධිය රතු වී දැඩිව ඉදිමී ඇත්නම් තදින් සම්බාහනය නොකරන්න.',
            ),
          ],
          helpfulFoods: ['කැල්සියම් බහුල ආහාර, කොළ පැහැති පලා වර්ග සහ අමු ඉඟුරු/කහ'],
          foodsToAvoid: ['බර වැඩිවන අධික සීනි සහ පිටි සහිත ආහාර'],
          whenToSeeDoctor: [
            'වේදනාව කකුලට පැතිරීම හෝ කකුල් හිරිවැටීම',
            'අනතුරකින් පසු වේදනාව හෝ සන්ධියේ උණ/ඉදිමුම',
          ],
        ),
        english: const IllnessLanguageGuide(
          illnessName: 'Joint & Back Pain',
          overview: 'Aching or stiffness in the knees, lower back, or muscles due to posture strain, overuse, or joint wear.',
          commonCauses: ['Prolonged poor posture or heavy lifting', 'Joint stiffness and inflammation'],
          keySymptoms: ['Dull or sharp ache in joints or lower back', 'Morning stiffness'],
          instantReliefRemedies: [
            QuickReliefItem(
              title: 'Warm Compress (Thewilla)',
              method: 'Apply a warm water bottle or warm damp towel to the stiff area for 15 minutes.',
              howItHelps: 'Improves blood flow and relaxes tight muscles quickly.',
            ),
          ],
          sinhalaRemedies: [
            SinhalaRemedyItem(
              name: 'Nika Leaf Warm Poultice & Traditional Ayurvedic Oil',
              ingredients: ['Nika or Pawatta leaves', 'Traditional Ayurvedic oil (e.g. Pinda / Mahanarayana oil)'],
              preparationAndUsage: 'Warm oil gently, apply lightly without heavy pressure, and follow with warm compress.',
              caution: 'Do not massage aggressively if the joint is hot, red, or acutely swollen.',
            ),
          ],
          helpfulFoods: ['Calcium-rich foods, leafy greens, turmeric & ginger in meals'],
          foodsToAvoid: ['Excess sugary and processed foods that promote inflammation'],
          whenToSeeDoctor: [
            'Pain radiating down the leg with numbness or weakness',
            'Pain after a fall/injury or fever with swollen joints',
          ],
        ),
        medicalDisclaimer:
            'දිගුකාලීන සන්ධි හෝ කොන්දේ වේදනාවකදී වෛද්‍යවරයෙකු හමුවන්න.',
      ),
    ),

    // 8. Skin Rash / Itching & Insomnia
    _OfflineRemedyEntry(
      keywords: ['rash', 'itch', 'skin', 'සමේ', 'කැසීම', 'පලු', 'same'],
      build: (query) => IllnessRemedyResult(
        id: 'offline_skin',
        query: query,
        timestamp: DateTime.now(),
        isEmergencyCondition: false,
        severityLevel: 'Mild',
        sinhala: const IllnessLanguageGuide(
          illnessName: 'සමේ කැසීම සහ පලු දැමීම',
          overview: 'අසාත්මිකතා, දහඩිය බිබිලි හෝ කෘමි දෂ්ටන නිසා සමේ රතු වීම සහ කැසීම ඇතිවන තත්ත්වයකි.',
          commonCauses: ['ආහාර හෝ ඖෂධ අසාත්මිකතා', 'දහඩිය රැඳීම හෝ කෘමි දෂ්ටන'],
          keySymptoms: ['සම රතු වීම, පලු දැමීම සහ කැසීම'],
          instantReliefRemedies: [
            QuickReliefItem(
              title: 'සිසිල් ජලයෙන් සේදීම සහ නැවුම් කෝමාරිකා ආලේපය',
              method: 'පිරිසිදු සිසිල් ජලයෙන් සෝදා, නැවුම් කෝමාරිකා සුදු මදය සියුම්ව ආලේප කරන්න.',
              howItHelps: 'සමේ දැවිල්ල සහ කැසීම එවෙලෙම සමනය කරයි.',
            ),
          ],
          sinhalaRemedies: [
            SinhalaRemedyItem(
              name: 'කොහොඹ කොළ සහ අමු කහ තැම්බූ වතුරෙන් සේදීම',
              ingredients: ['කොහොඹ කොළ මිටක්', 'අමු කහ කැබැල්ලක්'],
              preparationAndUsage: 'වතුරේ තම්බා සම්පූර්ණයෙන් නිවුණු පසු කැසීම ඇති ස්ථානය සෝදන්න.',
              caution: 'තුවාල විවෘතව ඇත්නම් හෝ සැරව ගලයි නම් වෛද්‍යවරයෙකු හමුවන්න.',
            ),
          ],
          helpfulFoods: ['පිරිසිදු වතුර, පලා වර්ග සහ කොළ කැඳ'],
          foodsToAvoid: ['ඉස්සෝ, දැල්ලෝ, අන්නාසි වැනි අසාත්මිකතා ඇති කරන ආහාර'],
          whenToSeeDoctor: [
            'තොල්, ඇස් හෝ මුහුණ ඉදිමීම හෝ හුස්ම ගැනීමේ අපහසුව (වහාම 1990 අමතන්න!)',
            'ඖෂධයක් ගත් පසු මුළු ඇඟේම පලු දැමීම',
          ],
        ),
        english: const IllnessLanguageGuide(
          illnessName: 'Skin Rash & Itching',
          overview: 'Localized skin redness, hives, or itching due to mild allergies, heat rash, or insect bites.',
          commonCauses: ['Food/drug allergies or contact irritants', 'Sweat/heat rash or insect bites'],
          keySymptoms: ['Red patches, bumps, and itching'],
          instantReliefRemedies: [
            QuickReliefItem(
              title: 'Cool Water Wash & Fresh Aloe Vera Gel',
              method: 'Rinse gently with cool clean water and apply pure white aloe vera gel.',
              howItHelps: 'Immediately cools skin inflammation and relieves itching.',
            ),
          ],
          sinhalaRemedies: [
            SinhalaRemedyItem(
              name: 'Neem Leaf (Kohomba) & Turmeric Cool Wash',
              ingredients: ['Handful of neem leaves', 'Small piece fresh turmeric'],
              preparationAndUsage: 'Boil in water, let cool completely, and gently wash the affected area.',
              caution: 'Avoid on open weeping wounds; see a doctor if spreading.',
            ),
          ],
          helpfulFoods: ['Plenty of water, fresh vegetables, herbal porridge'],
          foodsToAvoid: ['Known allergy triggers like prawns, pineapple, or shellfish'],
          whenToSeeDoctor: [
            'Swelling of lips/face or trouble breathing (Call 1990 immediately!)',
            'Widespread rash appearing after starting a new medication',
          ],
        ),
        medicalDisclaimer:
            'මුහුණ ඉදිමීම හෝ හුස්ම අපහසුව ඇත්නම් වහාම හදිසි ප්‍රතිකාර ලබා ගන්න.',
      ),
    ),

    // 9. Insomnia (නින්ද නොයාම)
    _OfflineRemedyEntry(
      keywords: ['insomnia', 'sleep', 'නින්ද', 'ninda'],
      build: (query) => IllnessRemedyResult(
        id: 'offline_insomnia',
        query: query,
        timestamp: DateTime.now(),
        isEmergencyCondition: false,
        severityLevel: 'Mild',
        sinhala: const IllnessLanguageGuide(
          illnessName: 'නින්ද නොයාම (Insomnia)',
          overview: 'මානසික ආතතිය, රාත්‍රී දුරකථන භාවිතය හෝ සවස කෝපි/තේ පානය නිසා සුව නින්දක් නොලැබීමයි.',
          commonCauses: ['මානසික ආතතිය සහ නින්දට පෙර දුරකථන තිර බැලීම', 'සවස කැෆේන් (තේ/කෝපි) පානය'],
          keySymptoms: ['නින්ද යාමට පැය ගණනක් ගත වීම හෝ මධ්‍යම රාත්‍රියේ ඇහැරීම'],
          instantReliefRemedies: [
            QuickReliefItem(
              title: '4-7-8 ගැඹුරු හුස්ම ගැනීමේ ව්‍යායාමය',
              method: 'තත්පර 4ක් නාසයෙන් හුස්ම ගෙන, තත්පර 7ක් රඳවා, තත්පර 8ක් කටින් සෙමෙන් පිට කරන්න (වට 4ක්).',
              howItHelps: 'ස්නායු පද්ධතිය සන්සුන් කර ඉක්මනින් නින්දට යොමු කරයි.',
            ),
          ],
          sinhalaRemedies: [
            SinhalaRemedyItem(
              name: 'සාදික්කා කුඩු ස්වල්පයක් සමඟ උණුසුම් කිරි වීදුරුවක්',
              ingredients: ['උණුසුම් කිරි කෝප්ප 1', 'සාදික්කා කුඩු කුඩා පිංචක් (ඉතා ස්වල්පයක්)'],
              preparationAndUsage: 'නින්දට විනාඩි 30කට පෙර මද උණුසුම්ව පානය කරන්න.',
              caution: 'සාදික්කා ඉතා ස්වල්පයක් (pinch) පමණක් භාවිත කරන්න; ලැක්ටෝස් අසාත්මික අය කිරි වෙනුවට බෙලි මල් ගන්න.',
            ),
          ],
          helpfulFoods: ['උණුසුම් කිරි, බෙලි මල් සහ සැහැල්ලු රාත්‍රී ආහාර'],
          foodsToAvoid: ['සවස 4න් පසු තේ/කෝපි, නින්දට පෙර දුරකථන භාවිතය'],
          whenToSeeDoctor: ['සති කිහිපයකට වඩා නින්ද නොයාම දෛනික ජීවිතයට බාධා කරයි නම්'],
        ),
        english: const IllnessLanguageGuide(
          illnessName: 'Insomnia (Trouble Sleeping)',
          overview: 'Difficulty falling or staying asleep often linked to stress, late screen time, or afternoon caffeine.',
          commonCauses: ['Stress, anxiety, and blue light from phones before bed', 'Tea or coffee late in the day'],
          keySymptoms: ['Lying awake for hours or waking frequently at night'],
          instantReliefRemedies: [
            QuickReliefItem(
              title: '4-7-8 Calming Breathing Technique',
              method: 'Inhale gently for 4 seconds, hold for 7 seconds, exhale slowly for 8 seconds (repeat 4 cycles).',
              howItHelps: 'Activates the relaxation response and lowers heart rate rapidly.',
            ),
          ],
          sinhalaRemedies: [
            SinhalaRemedyItem(
              name: 'Warm Milk with a Tiny Pinch of Nutmeg (Sadikka)',
              ingredients: ['1 cup warm milk', '1 tiny pinch nutmeg powder'],
              preparationAndUsage: 'Drink warm 30 minutes before bedtime with screens turned off.',
              caution: 'Use only a tiny pinch of nutmeg; substitute Beli Mal tea if lactose-intolerant.',
            ),
          ],
          helpfulFoods: ['Warm milk, Beli Mal tea, light early dinner'],
          foodsToAvoid: ['Tea/coffee after 4 PM and bright phone screens in bed'],
          whenToSeeDoctor: ['If insomnia persists for several weeks and affects daily functioning'],
        ),
        medicalDisclaimer:
            'දිගුකාලීන නින්ද නොයාමකදී සුදුසුකම් ලත් වෛද්‍යවරයෙකුගේ උපදෙස් ලබා ගන්න.',
      ),
    ),
  ];
}

class _OfflineRemedyEntry {
  final List<String> keywords;
  final IllnessRemedyResult Function(String query) build;

  const _OfflineRemedyEntry({
    required this.keywords,
    required this.build,
  });
}
