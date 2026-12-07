import 'tflite_label_parser.dart';

/// The winning disease for one inference, with its summed confidence and the
/// index of the most likely raw label (plant) within that disease.
typedef DiseasePick = ({String disease, double confidence, int labelIndex});

/// Results are reported by disease, not by plant: the model often names the
/// wrong plant but the right disease (a grape black-rot photo comes back
/// "Black Rot (Apple)"), so each disease's scores are summed across all its
/// plants before the confidence threshold is applied. The plant of
/// [DiseasePick.labelIndex] is kept only as data (it pre-fills the Save to My
/// Garden species field); screens don't show it.
DiseasePick pickBestDisease(List<String> labels, List<double> scores) {
  final diseases = [
    for (final label in labels)
      TFLiteLabelParser.canonicalDiseaseType(
        TFLiteLabelParser.parse(label).diseaseRaw,
      ),
  ];
  final totals = <String, double>{};
  for (var i = 0; i < scores.length; i++) {
    totals[diseases[i]] = (totals[diseases[i]] ?? 0) + scores[i];
  }
  final best = totals.entries.reduce((a, b) => b.value > a.value ? b : a);

  var labelIndex = diseases.indexOf(best.key);
  for (var i = labelIndex + 1; i < scores.length; i++) {
    if (diseases[i] == best.key && scores[i] > scores[labelIndex]) {
      labelIndex = i;
    }
  }
  return (disease: best.key, confidence: best.value, labelIndex: labelIndex);
}
