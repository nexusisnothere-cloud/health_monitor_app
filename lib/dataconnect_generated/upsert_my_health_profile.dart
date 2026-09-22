part of 'generated.dart';

class UpsertMyHealthProfileVariablesBuilder {
  String name;
  Optional<String> _lastName = Optional.optional(nativeFromJson, nativeToJson);
  Optional<String> _maternalLastName = Optional.optional(nativeFromJson, nativeToJson);
  Optional<String> _email = Optional.optional(nativeFromJson, nativeToJson);
  Optional<int> _age = Optional.optional(nativeFromJson, nativeToJson);
  Optional<String> _gender = Optional.optional(nativeFromJson, nativeToJson);
  Optional<String> _condition = Optional.optional(nativeFromJson, nativeToJson);
  Optional<String> _allergies = Optional.optional(nativeFromJson, nativeToJson);
  Optional<String> _chronicDiseases = Optional.optional(nativeFromJson, nativeToJson);
  Optional<double> _weightKg = Optional.optional(nativeFromJson, nativeToJson);
  Optional<double> _heightCm = Optional.optional(nativeFromJson, nativeToJson);
  Optional<String> _profilePhotoUrl = Optional.optional(nativeFromJson, nativeToJson);
  Optional<bool> _accelerometerAvailable = Optional.optional(nativeFromJson, nativeToJson);
  Optional<bool> _activityRecognitionGranted = Optional.optional(nativeFromJson, nativeToJson);
  Optional<int> _dailyGoal = Optional.optional(nativeFromJson, nativeToJson);
  Optional<int> _weeklyGoal = Optional.optional(nativeFromJson, nativeToJson);
  Optional<int> _monthlyGoal = Optional.optional(nativeFromJson, nativeToJson);

  final FirebaseDataConnect _dataConnect;  UpsertMyHealthProfileVariablesBuilder lastName(String? t) {
   _lastName.value = t;
   return this;
  }
  UpsertMyHealthProfileVariablesBuilder maternalLastName(String? t) {
   _maternalLastName.value = t;
   return this;
  }
  UpsertMyHealthProfileVariablesBuilder email(String? t) {
   _email.value = t;
   return this;
  }
  UpsertMyHealthProfileVariablesBuilder age(int? t) {
   _age.value = t;
   return this;
  }
  UpsertMyHealthProfileVariablesBuilder gender(String? t) {
   _gender.value = t;
   return this;
  }
  UpsertMyHealthProfileVariablesBuilder condition(String? t) {
   _condition.value = t;
   return this;
  }
  UpsertMyHealthProfileVariablesBuilder allergies(String? t) {
   _allergies.value = t;
   return this;
  }
  UpsertMyHealthProfileVariablesBuilder chronicDiseases(String? t) {
   _chronicDiseases.value = t;
   return this;
  }
  UpsertMyHealthProfileVariablesBuilder weightKg(double? t) {
   _weightKg.value = t;
   return this;
  }
  UpsertMyHealthProfileVariablesBuilder heightCm(double? t) {
   _heightCm.value = t;
   return this;
  }
  UpsertMyHealthProfileVariablesBuilder profilePhotoUrl(String? t) {
   _profilePhotoUrl.value = t;
   return this;
  }
  UpsertMyHealthProfileVariablesBuilder accelerometerAvailable(bool? t) {
   _accelerometerAvailable.value = t;
   return this;
  }
  UpsertMyHealthProfileVariablesBuilder activityRecognitionGranted(bool? t) {
   _activityRecognitionGranted.value = t;
   return this;
  }
  UpsertMyHealthProfileVariablesBuilder dailyGoal(int? t) {
   _dailyGoal.value = t;
   return this;
  }
  UpsertMyHealthProfileVariablesBuilder weeklyGoal(int? t) {
   _weeklyGoal.value = t;
   return this;
  }
  UpsertMyHealthProfileVariablesBuilder monthlyGoal(int? t) {
   _monthlyGoal.value = t;
   return this;
  }

  UpsertMyHealthProfileVariablesBuilder(this._dataConnect, {required  this.name,});
  Deserializer<UpsertMyHealthProfileData> dataDeserializer = (dynamic json)  => UpsertMyHealthProfileData.fromJson(jsonDecode(json));
  Serializer<UpsertMyHealthProfileVariables> varsSerializer = (UpsertMyHealthProfileVariables vars) => jsonEncode(vars.toJson());
  Future<OperationResult<UpsertMyHealthProfileData, UpsertMyHealthProfileVariables>> execute() {
    return ref().execute();
  }

  MutationRef<UpsertMyHealthProfileData, UpsertMyHealthProfileVariables> ref() {
    UpsertMyHealthProfileVariables vars= UpsertMyHealthProfileVariables(name: name,lastName: _lastName,maternalLastName: _maternalLastName,email: _email,age: _age,gender: _gender,condition: _condition,allergies: _allergies,chronicDiseases: _chronicDiseases,weightKg: _weightKg,heightCm: _heightCm,profilePhotoUrl: _profilePhotoUrl,accelerometerAvailable: _accelerometerAvailable,activityRecognitionGranted: _activityRecognitionGranted,dailyGoal: _dailyGoal,weeklyGoal: _weeklyGoal,monthlyGoal: _monthlyGoal,);
    return _dataConnect.mutation("UpsertMyHealthProfile", dataDeserializer, varsSerializer, vars);
  }
}

@immutable
class UpsertMyHealthProfileHealthProfileUpsert {
  final String id;
  UpsertMyHealthProfileHealthProfileUpsert.fromJson(dynamic json):
  
  id = nativeFromJson<String>(json['id']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final UpsertMyHealthProfileHealthProfileUpsert otherTyped = other as UpsertMyHealthProfileHealthProfileUpsert;
    return id == otherTyped.id;
    
  }
  @override
  int get hashCode => id.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['id'] = nativeToJson<String>(id);
    return json;
  }

  UpsertMyHealthProfileHealthProfileUpsert({
    required this.id,
  });
}

@immutable
class UpsertMyHealthProfileData {
  final UpsertMyHealthProfileHealthProfileUpsert healthProfile_upsert;
  UpsertMyHealthProfileData.fromJson(dynamic json):
  
  healthProfile_upsert = UpsertMyHealthProfileHealthProfileUpsert.fromJson(json['healthProfile_upsert']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final UpsertMyHealthProfileData otherTyped = other as UpsertMyHealthProfileData;
    return healthProfile_upsert == otherTyped.healthProfile_upsert;
    
  }
  @override
  int get hashCode => healthProfile_upsert.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['healthProfile_upsert'] = healthProfile_upsert.toJson();
    return json;
  }

  UpsertMyHealthProfileData({
    required this.healthProfile_upsert,
  });
}

@immutable
class UpsertMyHealthProfileVariables {
  final String name;
  late final Optional<String>lastName;
  late final Optional<String>maternalLastName;
  late final Optional<String>email;
  late final Optional<int>age;
  late final Optional<String>gender;
  late final Optional<String>condition;
  late final Optional<String>allergies;
  late final Optional<String>chronicDiseases;
  late final Optional<double>weightKg;
  late final Optional<double>heightCm;
  late final Optional<String>profilePhotoUrl;
  late final Optional<bool>accelerometerAvailable;
  late final Optional<bool>activityRecognitionGranted;
  late final Optional<int>dailyGoal;
  late final Optional<int>weeklyGoal;
  late final Optional<int>monthlyGoal;
  @Deprecated('fromJson is deprecated for Variable classes as they are no longer required for deserialization.')
  UpsertMyHealthProfileVariables.fromJson(Map<String, dynamic> json):
  
  name = nativeFromJson<String>(json['name']) {
  
  
  
    lastName = Optional.optional(nativeFromJson, nativeToJson);
    lastName.value = json['lastName'] == null ? null : nativeFromJson<String>(json['lastName']);
  
  
    maternalLastName = Optional.optional(nativeFromJson, nativeToJson);
    maternalLastName.value = json['maternalLastName'] == null ? null : nativeFromJson<String>(json['maternalLastName']);
  
  
    email = Optional.optional(nativeFromJson, nativeToJson);
    email.value = json['email'] == null ? null : nativeFromJson<String>(json['email']);
  
  
    age = Optional.optional(nativeFromJson, nativeToJson);
    age.value = json['age'] == null ? null : nativeFromJson<int>(json['age']);
  
  
    gender = Optional.optional(nativeFromJson, nativeToJson);
    gender.value = json['gender'] == null ? null : nativeFromJson<String>(json['gender']);
  
  
    condition = Optional.optional(nativeFromJson, nativeToJson);
    condition.value = json['condition'] == null ? null : nativeFromJson<String>(json['condition']);
  
  
    allergies = Optional.optional(nativeFromJson, nativeToJson);
    allergies.value = json['allergies'] == null ? null : nativeFromJson<String>(json['allergies']);
  
  
    chronicDiseases = Optional.optional(nativeFromJson, nativeToJson);
    chronicDiseases.value = json['chronicDiseases'] == null ? null : nativeFromJson<String>(json['chronicDiseases']);
  
  
    weightKg = Optional.optional(nativeFromJson, nativeToJson);
    weightKg.value = json['weightKg'] == null ? null : nativeFromJson<double>(json['weightKg']);
  
  
    heightCm = Optional.optional(nativeFromJson, nativeToJson);
    heightCm.value = json['heightCm'] == null ? null : nativeFromJson<double>(json['heightCm']);
  
  
    profilePhotoUrl = Optional.optional(nativeFromJson, nativeToJson);
    profilePhotoUrl.value = json['profilePhotoUrl'] == null ? null : nativeFromJson<String>(json['profilePhotoUrl']);
  
  
    accelerometerAvailable = Optional.optional(nativeFromJson, nativeToJson);
    accelerometerAvailable.value = json['accelerometerAvailable'] == null ? null : nativeFromJson<bool>(json['accelerometerAvailable']);
  
  
    activityRecognitionGranted = Optional.optional(nativeFromJson, nativeToJson);
    activityRecognitionGranted.value = json['activityRecognitionGranted'] == null ? null : nativeFromJson<bool>(json['activityRecognitionGranted']);
  
  
    dailyGoal = Optional.optional(nativeFromJson, nativeToJson);
    dailyGoal.value = json['dailyGoal'] == null ? null : nativeFromJson<int>(json['dailyGoal']);
  
  
    weeklyGoal = Optional.optional(nativeFromJson, nativeToJson);
    weeklyGoal.value = json['weeklyGoal'] == null ? null : nativeFromJson<int>(json['weeklyGoal']);
  
  
    monthlyGoal = Optional.optional(nativeFromJson, nativeToJson);
    monthlyGoal.value = json['monthlyGoal'] == null ? null : nativeFromJson<int>(json['monthlyGoal']);
  
  }
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final UpsertMyHealthProfileVariables otherTyped = other as UpsertMyHealthProfileVariables;
    return name == otherTyped.name && 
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
    monthlyGoal == otherTyped.monthlyGoal;
    
  }
  @override
  int get hashCode => Object.hashAll([name.hashCode, lastName.hashCode, maternalLastName.hashCode, email.hashCode, age.hashCode, gender.hashCode, condition.hashCode, allergies.hashCode, chronicDiseases.hashCode, weightKg.hashCode, heightCm.hashCode, profilePhotoUrl.hashCode, accelerometerAvailable.hashCode, activityRecognitionGranted.hashCode, dailyGoal.hashCode, weeklyGoal.hashCode, monthlyGoal.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['name'] = nativeToJson<String>(name);
    if(lastName.state == OptionalState.set) {
      json['lastName'] = lastName.toJson();
    }
    if(maternalLastName.state == OptionalState.set) {
      json['maternalLastName'] = maternalLastName.toJson();
    }
    if(email.state == OptionalState.set) {
      json['email'] = email.toJson();
    }
    if(age.state == OptionalState.set) {
      json['age'] = age.toJson();
    }
    if(gender.state == OptionalState.set) {
      json['gender'] = gender.toJson();
    }
    if(condition.state == OptionalState.set) {
      json['condition'] = condition.toJson();
    }
    if(allergies.state == OptionalState.set) {
      json['allergies'] = allergies.toJson();
    }
    if(chronicDiseases.state == OptionalState.set) {
      json['chronicDiseases'] = chronicDiseases.toJson();
    }
    if(weightKg.state == OptionalState.set) {
      json['weightKg'] = weightKg.toJson();
    }
    if(heightCm.state == OptionalState.set) {
      json['heightCm'] = heightCm.toJson();
    }
    if(profilePhotoUrl.state == OptionalState.set) {
      json['profilePhotoUrl'] = profilePhotoUrl.toJson();
    }
    if(accelerometerAvailable.state == OptionalState.set) {
      json['accelerometerAvailable'] = accelerometerAvailable.toJson();
    }
    if(activityRecognitionGranted.state == OptionalState.set) {
      json['activityRecognitionGranted'] = activityRecognitionGranted.toJson();
    }
    if(dailyGoal.state == OptionalState.set) {
      json['dailyGoal'] = dailyGoal.toJson();
    }
    if(weeklyGoal.state == OptionalState.set) {
      json['weeklyGoal'] = weeklyGoal.toJson();
    }
    if(monthlyGoal.state == OptionalState.set) {
      json['monthlyGoal'] = monthlyGoal.toJson();
    }
    return json;
  }

  UpsertMyHealthProfileVariables({
    required this.name,
    required this.lastName,
    required this.maternalLastName,
    required this.email,
    required this.age,
    required this.gender,
    required this.condition,
    required this.allergies,
    required this.chronicDiseases,
    required this.weightKg,
    required this.heightCm,
    required this.profilePhotoUrl,
    required this.accelerometerAvailable,
    required this.activityRecognitionGranted,
    required this.dailyGoal,
    required this.weeklyGoal,
    required this.monthlyGoal,
  });
}

