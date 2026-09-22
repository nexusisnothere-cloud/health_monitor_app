library dataconnect_generated;
import 'package:firebase_data_connect/firebase_data_connect.dart';
import 'package:flutter/foundation.dart';
import 'dart:convert';

part 'upsert_my_health_profile.dart';

part 'add_health_sample.dart';

part 'get_my_health_profile.dart';

part 'list_my_health_samples.dart';







class ExampleConnector {
  
  
  UpsertMyHealthProfileVariablesBuilder upsertMyHealthProfile ({required String name, }) {
    return UpsertMyHealthProfileVariablesBuilder(dataConnect, name: name,);
  }
  
  
  AddHealthSampleVariablesBuilder addHealthSample ({required Timestamp recordedAt, required int steps, required double calories, required double waterLiters, required double distanceKm, }) {
    return AddHealthSampleVariablesBuilder(dataConnect, recordedAt: recordedAt,steps: steps,calories: calories,waterLiters: waterLiters,distanceKm: distanceKm,);
  }
  
  
  GetMyHealthProfileVariablesBuilder getMyHealthProfile () {
    return GetMyHealthProfileVariablesBuilder(dataConnect, );
  }
  
  
  ListMyHealthSamplesVariablesBuilder listMyHealthSamples () {
    return ListMyHealthSamplesVariablesBuilder(dataConnect, );
  }
  

  static ConnectorConfig connectorConfig = ConnectorConfig(
    'us-east4',
    'example',
    'healthmonitorapp',
  );

  ExampleConnector({required this.dataConnect});
  static ExampleConnector get instance {
    
    CacheSettings cacheSettings = CacheSettings(
      maxAge: Duration(milliseconds:0),
      storage: CacheStorage.persistent,
    );
    
    return ExampleConnector(
        dataConnect: FirebaseDataConnect.instanceFor(
            connectorConfig: connectorConfig,
            
            cacheSettings: cacheSettings,
            
            sdkType: CallerSDKType.generated));
  }

  FirebaseDataConnect dataConnect;
}
