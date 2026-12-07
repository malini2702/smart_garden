/// Supplies `PlantDiagnosisResult.plantSpeciesLatin` for each plant in
/// `assets/models/plantulus_labels.txt` — see MODEL_INTEGRATION.md §5. The
/// model's plant names are already display-ready, so [commonName] passes
/// them through unchanged.
class TFLiteSpeciesDisplay {
  const TFLiteSpeciesDisplay._();

  static String commonName(String rawSpecies) => rawSpecies;

  static String? latinName(String rawSpecies) => _latinNames[rawSpecies];

  // Cactus is omitted: the model's "Cactus" class covers multiple genera,
  // so no single binomial is accurate.
  static const _latinNames = <String, String>{
    'Aloe': 'Aloe vera',
    'Apple': 'Malus domestica',
    'Bell Pepper': 'Capsicum annuum',
    'Blueberry': 'Vaccinium corymbosum',
    'Cherry': 'Prunus cerasus',
    'Corn (Maize)': 'Zea mays',
    'Grape': 'Vitis vinifera',
    'Money Plant': 'Epipremnum aureum',
    'Orange': 'Citrus sinensis',
    'Peach': 'Prunus persica',
    'Potato': 'Solanum tuberosum',
    'Raspberry': 'Rubus idaeus',
    'Snake Plant': 'Dracaena trifasciata',
    'Soybean': 'Glycine max',
    'Spider Plant': 'Chlorophytum comosum',
    'Squash': 'Cucurbita pepo',
    'Strawberry': 'Fragaria × ananassa',
    'Tomato': 'Solanum lycopersicum',
  };
}
