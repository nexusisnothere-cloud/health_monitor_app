part of 'generated.dart';

class AddHealthSampleVariablesBuilder {
  Timestamp recordedAt;
  int steps;
  double calories;
  double waterLiters;
  double distanceKm;

  final FirebaseDataConnect _dataConnect;
  AddHealthSampleVariablesBuilder(this._dataConnect, {required  this.recordedAt,required  this.steps,required  this.calories,required  this.waterLiters,required  this.distanceKm,});
  Deserializer<AddHealthSampleData> dataDeserializer = (dynamic json)  => AddHealthSampleData.fromJson(jsonDecode(json));
  Serializer<AddHealthSampleVariables> varsSerializer = (AddHealthSampleVariables vars) => jsonEncode(vars.toJson());
  Future<OperationResult<AddHealthSampleData, AddHealthSampleVariables>> execute() {
    return ref().execute();
  }

  MutationRef<AddHealthSampleData, AddHealthSampleVariables> ref() {
    AddHealthSampleVariables vars= AddHealthSampleVariables(recordedAt: recordedAt,steps: steps,calories: calories,waterLiters: waterLiters,distanceKm: distanceKm,);
    return _dataConnect.mutation("AddHealthSample", dataDeserializer, varsSerializer, vars);
  }
}

@immutable
class AddHealthSampleHealthSampleUpsert {
  final String profileId;
  final Timestamp recordedAt;
  AddHealthSampleHealthSampleUpsert.fromJson(dynamic json):
  
  profileId = nativeFromJson<String>(json['profileId']),
  recordedAt = Timestamp.fromJson(json['recordedAt']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final AddHealthSampleHealthSampleUpsert otherTyped = other as AddHealthSampleHealthSampleUpsert;
    return profileId == otherTyped.profileId && 
    recordedAt == otherTyped.recordedAt;
    
  }
  @override
  int get hashCode => Object.hashAll([profileId.hashCode, recordedAt.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['profileId'] = nativeToJson<String>(profileId);
    json['recordedAt'] = recordedAt.toJson();
    return json;
  }

  AddHealthSampleHealthSampleUpsert({
    required this.profileId,
    required this.recordedAt,
  });
}

@immutable
class AddHealthSampleData {
  final AddHealthSampleHealthSampleUpsert healthSample_upsert;
  AddHealthSampleData.fromJson(dynamic json):
  
  healthSample_upsert = AddHealthSampleHealthSampleUpsert.fromJson(json['healthSample_upsert']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final AddHealthSampleData otherTyped = other as AddHealthSampleData;
    return healthSample_upsert == otherTyped.healthSample_upsert;
    
  }
  @override
  int get hashCode => healthSample_upsert.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['healthSample_upsert'] = healthSample_upsert.toJson();
    return json;
  }

  AddHealthSampleData({
    required this.healthSample_upsert,
  });
}

@immutable
class AddHealthSampleVariables {
  final Timestamp recordedAt;
  final int steps;
  final double calories;
  final double waterLiters;
  final double distanceKm;
  @Deprecated('fromJson is deprecated for Variable classes as they are no longer required for deserialization.')
  AddHealthSampleVariables.fromJson(Map<String, dynamic> json):
  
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

    final AddHealthSampleVariables otherTyped = other as AddHealthSampleVariables;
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

  AddHealthSampleVariables({
    required this.recordedAt,
    required this.steps,
    required this.calories,
    required this.waterLiters,
    required this.distanceKm,
  });
}

