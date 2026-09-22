part of 'generated.dart';

class ListMyHealthSamplesVariablesBuilder {
  
  final FirebaseDataConnect _dataConnect;
  ListMyHealthSamplesVariablesBuilder(this._dataConnect, );
  Deserializer<ListMyHealthSamplesData> dataDeserializer = (dynamic json)  => ListMyHealthSamplesData.fromJson(jsonDecode(json));
  
  Future<QueryResult<ListMyHealthSamplesData, void>> execute({QueryFetchPolicy fetchPolicy = QueryFetchPolicy.preferCache}) {
    return ref().execute(fetchPolicy: fetchPolicy);
  }

  QueryRef<ListMyHealthSamplesData, void> ref() {
    
    return _dataConnect.query("ListMyHealthSamples", dataDeserializer, emptySerializer, null);
  }
}

@immutable
class ListMyHealthSamplesHealthSamples {
  final Timestamp recordedAt;
  final int steps;
  final double calories;
  final double waterLiters;
  final double distanceKm;
  ListMyHealthSamplesHealthSamples.fromJson(dynamic json):
  
  recordedAt = Timestamp.fromJson(json['recordedAt']),
  steps = nativeFromJson<int>(json['steps']),
  calories = nativeFromJson<double>(json['calories']),
  waterLiters = nativeFromJson<double>(json['waterLiters']),
  distanceKm = nativeFromJson<double>(json['distanceKm']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final ListMyHealthSamplesHealthSamples otherTyped = other as ListMyHealthSamplesHealthSamples;
    return recordedAt == otherTyped.recordedAt && 
    steps == otherTyped.steps && 
    calories == otherTyped.calories && 
    waterLiters == otherTyped.waterLiters && 
    distanceKm == otherTyped.distanceKm;
    
  }
  @override
  int get hashCode => Object.hashAll([recordedAt.hashCode, steps.hashCode, calories.hashCode, waterLiters.hashCode, distanceKm.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['recordedAt'] = recordedAt.toJson();
    json['steps'] = nativeToJson<int>(steps);
    json['calories'] = nativeToJson<double>(calories);
    json['waterLiters'] = nativeToJson<double>(waterLiters);
    json['distanceKm'] = nativeToJson<double>(distanceKm);
    return json;
  }

  ListMyHealthSamplesHealthSamples({
    required this.recordedAt,
    required this.steps,
    required this.calories,
    required this.waterLiters,
    required this.distanceKm,
  });
}

@immutable
class ListMyHealthSamplesData {
  final List<ListMyHealthSamplesHealthSamples> healthSamples;
  ListMyHealthSamplesData.fromJson(dynamic json):
  
  healthSamples = (json['healthSamples'] as List<dynamic>)
        .map((e) => ListMyHealthSamplesHealthSamples.fromJson(e))
        .toList();
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final ListMyHealthSamplesData otherTyped = other as ListMyHealthSamplesData;
    return healthSamples == otherTyped.healthSamples;
    
  }
  @override
  int get hashCode => healthSamples.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['healthSamples'] = healthSamples.map((e) => e.toJson()).toList();
    return json;
  }

  ListMyHealthSamplesData({
    required this.healthSamples,
  });
}

