class Disease {
  final int? id;
  final String name;
  final String? description;
  final String? treatment;
  final String? prevention;
  final String? imageUrl;
  final List<Symptom> symptoms;

  Disease({
    this.id,
    required this.name,
    this.description,
    this.treatment,
    this.prevention,
    this.imageUrl,
    this.symptoms = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'treatment': treatment,
      'prevention': prevention,
      'image_url': imageUrl,
    };
  }

  factory Disease.fromMap(Map<String, dynamic> map, {List<Symptom>? symptoms}) {
    return Disease(
      id: map['id'],
      name: map['name'],
      description: map['description'],
      treatment: map['treatment'],
      prevention: map['prevention'],
      imageUrl: map['image_url'],
      symptoms: symptoms ?? [],
    );
  }
}

class Symptom {
  final int? id;
  final String name;

  Symptom({
    this.id,
    required this.name,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
    };
  }

  factory Symptom.fromMap(Map<String, dynamic> map) {
    return Symptom(
      id: map['id'],
      name: map['name'],
    );
  }
}

class DiagnosisMatch {
  final Disease disease;
  final int matchedSymptoms;
  final int totalSymptoms;

  const DiagnosisMatch({
    required this.disease,
    required this.matchedSymptoms,
    required this.totalSymptoms,
  });

  double get confidence =>
      totalSymptoms > 0 ? matchedSymptoms / totalSymptoms : 0.0;
}
