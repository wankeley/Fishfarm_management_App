import '../database/database_helper.dart';
import '../models/disease_model.dart';

class DiagnosisRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<List<Symptom>> getAllSymptoms() async {
    final db = await _dbHelper.database;
    final results = await db.query('symptoms', orderBy: 'name ASC');
    return results.map((map) => Symptom.fromMap(map)).toList();
  }

  Future<List<Disease>> getAllDiseases() async {
    final db = await _dbHelper.database;
    final diseases = await db.query('diseases');

    final List<Disease> result = [];
    for (final diseaseMap in diseases) {
      final symptoms = await _getSymptomsForDisease(diseaseMap['id'] as int);
      result.add(Disease.fromMap(diseaseMap, symptoms: symptoms));
    }
    return result;
  }

  Future<Disease?> getDiseaseById(int id) async {
    final db = await _dbHelper.database;
    final results = await db.query(
      'diseases',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (results.isNotEmpty) {
      final symptoms = await _getSymptomsForDisease(id);
      return Disease.fromMap(results.first, symptoms: symptoms);
    }
    return null;
  }

  Future<List<Symptom>> _getSymptomsForDisease(int diseaseId) async {
    final db = await _dbHelper.database;
    final results = await db.rawQuery('''
      SELECT s.* FROM symptoms s
      INNER JOIN disease_symptoms ds ON s.id = ds.symptom_id
      WHERE ds.disease_id = ?
    ''', [diseaseId]);
    return results.map((map) => Symptom.fromMap(map)).toList();
  }

  /// Diagnose diseases based on selected symptom IDs.
  Future<List<Disease>> diagnoseBySymptoms(List<int> symptomIds) async {
    final matches = await diagnoseWithScores(symptomIds);
    return matches.map((m) => m.disease).toList();
  }

  /// Diagnose diseases and include how many symptoms matched for confidence display.
  Future<List<DiagnosisMatch>> diagnoseWithScores(List<int> symptomIds) async {
    if (symptomIds.isEmpty) return [];

    final db = await _dbHelper.database;
    final placeholders = symptomIds.map((_) => '?').join(',');

    final results = await db.rawQuery('''
      SELECT d.*, COUNT(ds.symptom_id) as match_count
      FROM diseases d
      INNER JOIN disease_symptoms ds ON d.id = ds.disease_id
      WHERE ds.symptom_id IN ($placeholders)
      GROUP BY d.id
      ORDER BY match_count DESC, d.name ASC
    ''', symptomIds);

    final matches = <DiagnosisMatch>[];
    for (final diseaseMap in results) {
      final diseaseId = diseaseMap['id'] as int;
      final matchCount = (diseaseMap['match_count'] as num).toInt();
      final symptoms = await _getSymptomsForDisease(diseaseId);
      final disease = Disease.fromMap(diseaseMap, symptoms: symptoms);
      matches.add(DiagnosisMatch(
        disease: disease,
        matchedSymptoms: matchCount,
        totalSymptoms: symptoms.length,
      ));
    }
    return matches;
  }

  /// Search diseases by name.
  Future<List<Disease>> searchDiseases(String query) async {
    final db = await _dbHelper.database;
    final results = await db.query(
      'diseases',
      where: 'name LIKE ?',
      whereArgs: ['%$query%'],
    );

    final List<Disease> diseases = [];
    for (final diseaseMap in results) {
      final symptoms = await _getSymptomsForDisease(diseaseMap['id'] as int);
      diseases.add(Disease.fromMap(diseaseMap, symptoms: symptoms));
    }
    return diseases;
  }

  /// Add a new symptom.
  Future<Symptom> addSymptom(String name) async {
    final db = await _dbHelper.database;
    final id = await db.insert('symptoms', {'name': name});
    return Symptom(id: id, name: name);
  }

  /// Add a new disease with symptoms.
  Future<Disease> addDisease(Disease disease, List<int> symptomIds) async {
    final db = await _dbHelper.database;
    final diseaseId = await db.insert('diseases', disease.toMap()..remove('id'));

    for (final symptomId in symptomIds) {
      await db.insert('disease_symptoms', {
        'disease_id': diseaseId,
        'symptom_id': symptomId,
      });
    }

    final symptoms = await _getSymptomsForDisease(diseaseId);
    return Disease.fromMap({...disease.toMap(), 'id': diseaseId}, symptoms: symptoms);
  }
}
