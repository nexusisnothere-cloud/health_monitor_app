part of 'generated.dart';

class GetMyHealthProfileVariablesBuilder {
  
  final FirebaseDataConnect _dataConnect;
  GetMyHealthProfileVariablesBuilder(this._dataConnect, );
  Deserializer<GetMyHealthProfileData> dataDeserializer = (dynamic json)  => GetMyHealthProfileData.fromJson(jsonDecode(json));
  
  Future<QueryResult<GetMyHealthProfileData, void>> execute({QueryFetchPolicy fetchPolicy = QueryFetchPolicy.preferCache}) {
    return ref().execute(fetchPolicy: fetchPolicy);
  }

  QueryRef<GetMyHealthProfileData, void> ref() {
    
    return _dataConnect.query("GetMyHealthProfile", dataDeserializer, emptySerializer, null);
  }
}

@immutable
class GetMyHealthProfileHealthProfile {
  final String id;
  final String name;
  final String? lastName;
  final String? maternalLastName;
  final String? email;
  final int? age;
  final String? gender;
  final String? condition;
  final String? allergies;
  final String? chronicDiseases;
  final double? weightKg;
  final double? heightCm;
  final String? profilePhotoUrl;
  final bool? accelerometerAvailable;
  final bool? activityRecognitionGranted;
  final int? dailyGoal;
  final int? weeklyGoal;
  final int? monthlyGoal;
  final Timestamp updatedAt;
  GetMyHealthProfileHealthProfile.fromJson(dynamic json):
  
  id = nativeFromJson<String>(json['id']),
  name = nativeFromJson<String>(json['name']),
  lastName = json['lastName'] == null ? null : nativeFromJson<String>(json['lastName']),
  maternalLastName = json['maternalLastName'] == null ? null : nativeFromJson<String>(json['maternalLastName']),
  email = json['email'] == null ? null : nativeFromJson<String>(json['email']),
  age = json['age'] == null ? null : nativeFromJson<int>(json['age']),
  gender = json['gender'] == null ? null : nativeFromJson<String>(json['gender']),
  condition = json['condition'] == null ? null : nativeFromJson<String>(json['condition']),
  allergies = json['allergies'] == null ? null : nativeFromJson<String>(json['allergies']),
  chronicDiseases = json['chronicDiseases'] == null ? null : nativeFromJson<String>(json['chronicDiseases']),
  weightKg = json['weightKg'] == null ? null : nativeFromJson<double>(json['weightKg']),
  heightCm = json['heightCm'] == null ? null : nativeFromJson<double>(json['heightCm']),
  profilePhotoUrl = json['profilePhotoUrl'] == null ? null : nativeFromJson<String>(json['profilePhotoUrl']),
  accelerometerAvailable = json['accelerometerAvailable'] == null ? null : nativeFromJson<bool>(json['accelerometerAvailable']),
  activityRecognitionGranted = json['activityRecognitionGranted'] == null ? null : nativeFromJson<bool>(json['activityRecognitionGranted']),
  dailyGoal = json['dailyGoal'] == null ? null : nativeFromJson<int>(json['dailyGoal']),
  weeklyGoal = json['weeklyGoal'] == null ? null : nativeFromJson<int>(json['weeklyGoal']),
  monthlyGoal = json['monthlyGoal'] == null ? null : nativeFromJson<int>(json['monthlyGoal']),
  updatedAt = Timestamp.fromJson(json['updatedAt']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final GetMyHealthProfileHealthProfile otherTyped = other as GetMyHealthProfileHealthProfile;
    return id == otherTyped.id && 
    name == otherTyped.name && 
    lastName == otherTyped.lastName && 
    maternalLastName == otherTyped.maternalLastName && 
    email == otherTyped.email && 
    age == otherTyped.age && 
    gender == otherTyped.gender && 
    condition == otherTyped.condition && 
    allergies == otherTyped.allergies && 
    chronicDiseases == otherTyped.chronicDiseases && 
    weightKg == otherTyped.weightKg && 
    heightCm == otherTyped.heightCm && 
    profilePhotoUrl == otherTyped.profilePhotoUrl && 
    accelerometerAvailable == otherTyped.accelerometerAvailable && 
    activityRecognitionGranted == otherTyped.activityRecognitionGranted && 
    dailyGoal == otherTyped.dailyGoal && 
    weeklyGoal == otherTyped.weeklyGoal && 
    monthlyGoal == otherTyped.monthlyGoal && 
    updatedAt == otherTyped.updatedAt;
    
  }
  @override
  int get hashCode => Object.hashAll([id.hashCode, name.hashCode, lastName.hashCode, maternalLastName.hashCode, email.hashCode, age.hashCode, gender.hashCode, condition.hashCode, allergies.hashCode, chronicDiseases.hashCode, weightKg.hashCode, heightCm.hashCode, profilePhotoUrl.hashCode, accelerometerAvailable.hashCode, activityRecognitionGranted.hashCode, dailyGoal.hashCode, weeklyGoal.hashCode, monthlyGoal.hashCode, updatedAt.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['id'] = nativeToJson<String>(id);
    json['name'] = nativeToJson<String>(name);
    if (lastName != null) {
      json['lastName'] = nativeToJson<String?>(lastName);
    }
    if (maternalLastName != null) {
      json['maternalLastName'] = nativeToJson<String?>(maternalLastName);
    }
    if (email != null) {
      json['email'] = nativeToJson<String?>(email);
    }
    if (age != null) {
      json['age'] = nativeToJson<int?>(age);
    }
    if (gender != null) {
      json['gender'] = nativeToJson<String?>(gender);
    }
    if (condition != null) {
      json['condition'] = nativeToJson<String?>(condition);
    }
    if (allergies != null) {
      json['allergies'] = nativeToJson<String?>(allergies);
    }
    if (chronicDiseases != null) {
      json['chronicDiseases'] = nativeToJson<String?>(chronicDiseases);
    }
    if (weightKg != null) {
      json['weightKg'] = nativeToJson<double?>(weightKg);
    }
    if (heightCm != null) {
      json['heightCm'] = nativeToJson<double?>(heightCm);
    }
    if (profilePhotoUrl != null) {
      json['profilePhotoUrl'] = nativeToJson<String?>(profilePhotoUrl);
    }
    if (accelerometerAvailable != null) {
      json['accelerometerAvailable'] = nativeToJson<bool?>(accelerometerAvailable);
    }
    if (activityRecognitionGranted != null) {
      json['activityRecognitionGranted'] = nativeToJson<bool?>(activityRecognitionGranted);
    }
    if (dailyGoal != null) {
      json['dailyGoal'] = nativeToJson<int?>(dailyGoal);
    }
    if (weeklyGoal != null) {
      json['weeklyGoal'] = nativeToJson<int?>(weeklyGoal);
    }
    if (monthlyGoal != null) {
      json['monthlyGoal'] = nativeToJson<int?>(monthlyGoal);
    }
    json['updatedAt'] = updatedAt.toJson();
    return json;
  }

  GetMyHealthProfileHealthProfile({
    required this.id,
    required this.name,
    this.lastName,
    this.maternalLastName,
    this.email,
    this.age,
    this.gender,
    this.condition,
    this.allergies,
    this.chronicDiseases,
    this.weightKg,
    this.heightCm,
    this.profilePhotoUrl,
    this.accelerometerAvailable,
    this.activityRecognitionGranted,
    this.dailyGoal,
    this.weeklyGoal,
    this.monthlyGoal,
    required this.updatedAt,
  });
}

@immutable
class GetMyHealthProfileData {
  final GetMyHealthProfileHealthProfile? healthProfile;
  GetMyHealthProfileData.fromJson(dynamic json):
  
  healthProfile = json['healthProfile'] == null ? null : GetMyHealthProfileHealthProfile.fromJson(json['healthProfile']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final GetMyHealthProfileData otherTyped = other as GetMyHealthProfileData;
    return healthProfile == otherTyped.healthProfile;
    
  }
  @override
  int get hashCode => healthProfile.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    if (healthProfile != null) {
      json['healthProfile'] = healthProfile!.toJson();
    }
    return json;
  }

  GetMyHealthProfileData({
    this.healthProfile,
  });
}

