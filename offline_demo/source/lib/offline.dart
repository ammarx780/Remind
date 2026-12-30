import 'dart:html' as h;
import 'package:flutter/material.dart';
TextTheme textTheme(TextTheme t)=>t;
class FlutterSecureStorage{
 const FlutterSecureStorage();
 Future<String?> read({required String key})async=>h.window.localStorage[key];
 Future<void> write({required String key,required String value})async{h.window.localStorage[key]=value;}
 Future<void> delete({required String key})async{h.window.localStorage.remove(key);}
}
class User {bool isAnonymous=true; String uid='guest'; String? displayName,email;}
class FirebaseAuth{static final instance=FirebaseAuth();User? currentUser=User();Future<void> signOut()async{}}
class Firebase{static dynamic app()=>null;}
class FirebaseDatabase{static final instance=FirebaseDatabase();dynamic app;static dynamic instanceFor({app,databaseURL})=>instance;dynamic ref([String? path])=>DatabaseReference();}
class DatabaseReference{Stream<DatabaseEvent> get onValue=>const Stream.empty();dynamic child(String s)=>this;dynamic update(dynamic x){} dynamic get()async=>null;dynamic set(dynamic x){}dynamic remove(){}}
class DatabaseEvent{dynamic snapshot;}
class UserStatsService extends ChangeNotifier{
 static final instance=UserStatsService();int currentTab=0;String? pendingAction;bool isChatPrivateMode=false;
 void switchTab(int i,{String? action}){currentTab=i;pendingAction=action;notifyListeners();}
 void setChatPrivateMode(bool v){}void consumeAction(){pendingAction=null;}
 Future<void> migrateLocalDataToFirebase()async{}void incrementJournalCount(){} void logMood(dynamic a,dynamic b){}void undoLastMood(){}void clearAllState(){}Future<void> clearAllLocalData()async{}Future<bool> getUseCardMode()async=>false;void setUseCardMode(bool v){}Future<void> saveDassResult(dynamic a)async{}
}
class AnalyticsService{static Future<void> logSession(dynamic x)async{}static Future<void> migrateLocalDataToFirebase()async{}static Future<String?> getDassCooldownDate()async=>null;static Future<void> saveDassCooldown(dynamic v)async{}}
class BreathingStatsService{static Future<void> migrateLocalDataToFirebase()async{}}
class ActivitySession{ActivitySession({id,type,timestamp,duration,explicitMoodDelta});}
class Uuid{const Uuid();String v4()=>DateTime.now().microsecondsSinceEpoch.toString();}
class DateFormat{final String f;DateFormat(this.f);String format(DateTime t)=>t.toLocal().toString().substring(0,16);}
enum StressLevel{low,moderate,high}
class Offline extends StatelessWidget{const Offline({super.key,config,initialLevel,onNavigateToTab});@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(),body:const Text('Unavailable in offline preview'));}
typedef ChatScreen=Offline;
typedef ProgressScreen=Offline;
typedef SettingsScreen=Offline;
typedef RecommendationScreen=Offline;
typedef DoodleScreen=Offline;
typedef LoginSignupScreen=Offline;
typedef ExerciseScreen=Offline;
typedef ResilienceScreen=Offline;
typedef ChatHistoryDrawer=Offline;
extension ColorsCompat on Color{Color withValues({required double alpha})=>withOpacity(alpha);}
