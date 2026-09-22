# dataconnect_generated SDK

## Installation
```sh
flutter pub get firebase_data_connect
flutterfire configure
```
For more information, see [Flutter for Firebase installation documentation](https://firebase.google.com/docs/data-connect/flutter-sdk#use-core).

## Data Connect instance
Each connector creates a static class, with an instance of the `DataConnect` class that can be used to connect to your Data Connect backend and call operations.

### Connecting to the emulator

```dart
String host = 'localhost'; // or your host name
int port = 9399; // or your port number
ExampleConnector.instance.dataConnect.useDataConnectEmulator(host, port);
```

You can also call queries and mutations by using the connector class.
## Queries

### GetMyHealthProfile
#### Required Arguments
```dart
// No required arguments
ExampleConnector.instance.getMyHealthProfile().execute();
```



#### Return Type
`execute()` returns a `QueryResult<GetMyHealthProfileData, void>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

/// Result of a query request. Created to hold extra variables in the future.
class QueryResult<Data, Variables> extends OperationResult<Data, Variables> {
  QueryResult(super.dataConnect, super.data, super.ref);
}

final result = await ExampleConnector.instance.getMyHealthProfile();
GetMyHealthProfileData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
final ref = ExampleConnector.instance.getMyHealthProfile().ref();
ref.execute();

ref.subscribe(...);
```


### ListMyHealthSamples
#### Required Arguments
```dart
// No required arguments
ExampleConnector.instance.listMyHealthSamples().execute();
```



#### Return Type
`execute()` returns a `QueryResult<ListMyHealthSamplesData, void>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

/// Result of a query request. Created to hold extra variables in the future.
class QueryResult<Data, Variables> extends OperationResult<Data, Variables> {
  QueryResult(super.dataConnect, super.data, super.ref);
}

final result = await ExampleConnector.instance.listMyHealthSamples();
ListMyHealthSamplesData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
final ref = ExampleConnector.instance.listMyHealthSamples().ref();
ref.execute();

ref.subscribe(...);
```

## Mutations

### UpsertMyHealthProfile
#### Required Arguments
```dart
String name = ...;
ExampleConnector.instance.upsertMyHealthProfile(
  name: name,
).execute();
```

#### Optional Arguments
We return a builder for each query. For UpsertMyHealthProfile, we created `UpsertMyHealthProfileBuilder`. For queries and mutations with optional parameters, we return a builder class.
The builder pattern allows Data Connect to distinguish between fields that haven't been set and fields that have been set to null. A field can be set by calling its respective setter method like below:
```dart
class UpsertMyHealthProfileVariablesBuilder {
  ...
   UpsertMyHealthProfileVariablesBuilder lastName(String? t) {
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

  ...
}
ExampleConnector.instance.upsertMyHealthProfile(
  name: name,
)
.lastName(lastName)
.maternalLastName(maternalLastName)
.email(email)
.age(age)
.gender(gender)
.condition(condition)
.allergies(allergies)
.chronicDiseases(chronicDiseases)
.weightKg(weightKg)
.heightCm(heightCm)
.profilePhotoUrl(profilePhotoUrl)
.accelerometerAvailable(accelerometerAvailable)
.activityRecognitionGranted(activityRecognitionGranted)
.dailyGoal(dailyGoal)
.weeklyGoal(weeklyGoal)
.monthlyGoal(monthlyGoal)
.execute();
```

#### Return Type
`execute()` returns a `OperationResult<UpsertMyHealthProfileData, UpsertMyHealthProfileVariables>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

final result = await ExampleConnector.instance.upsertMyHealthProfile(
  name: name,
);
UpsertMyHealthProfileData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
String name = ...;

final ref = ExampleConnector.instance.upsertMyHealthProfile(
  name: name,
).ref();
ref.execute();
```


### AddHealthSample
#### Required Arguments
```dart
Timestamp recordedAt = ...;
int steps = ...;
double calories = ...;
double waterLiters = ...;
double distanceKm = ...;
ExampleConnector.instance.addHealthSample(
  recordedAt: recordedAt,
  steps: steps,
  calories: calories,
  waterLiters: waterLiters,
  distanceKm: distanceKm,
).execute();
```



#### Return Type
`execute()` returns a `OperationResult<AddHealthSampleData, AddHealthSampleVariables>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

final result = await ExampleConnector.instance.addHealthSample(
  recordedAt: recordedAt,
  steps: steps,
  calories: calories,
  waterLiters: waterLiters,
  distanceKm: distanceKm,
);
AddHealthSampleData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
Timestamp recordedAt = ...;
int steps = ...;
double calories = ...;
double waterLiters = ...;
double distanceKm = ...;

final ref = ExampleConnector.instance.addHealthSample(
  recordedAt: recordedAt,
  steps: steps,
  calories: calories,
  waterLiters: waterLiters,
  distanceKm: distanceKm,
).ref();
ref.execute();
```

