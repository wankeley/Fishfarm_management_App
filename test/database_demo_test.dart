import 'package:fish_farming/database/database_helper.dart';
import 'package:fish_farming/models/announcement_model.dart';
import 'package:fish_farming/models/feeding_schedule_model.dart';
import 'package:fish_farming/models/fish_stock_model.dart';
import 'package:fish_farming/models/maintenance_log_model.dart';
import 'package:fish_farming/models/pond_model.dart';
import 'package:fish_farming/models/user_model.dart';
import 'package:fish_farming/models/water_quality_model.dart';
import 'package:fish_farming/repositories/announcement_repository.dart';
import 'package:fish_farming/repositories/chat_repository.dart';
import 'package:fish_farming/repositories/diagnosis_repository.dart';
import 'package:fish_farming/repositories/maintenance_repository.dart';
import 'package:fish_farming/repositories/pond_repository.dart';
import 'package:fish_farming/repositories/schedule_repository.dart';
import 'package:fish_farming/repositories/stock_repository.dart';
import 'package:fish_farming/repositories/user_repository.dart';
import 'package:fish_farming/repositories/water_quality_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await DatabaseHelper.resetForTesting(path: inMemoryDatabasePath);
    await DatabaseHelper.instance.database;
  });

  tearDown(() async {
    await DatabaseHelper.instance.close();
  });

  test('seeds complete demo dataset in SQLite', () async {
    final db = await DatabaseHelper.instance.database;

    Future<int> count(String table) async {
      final result = await db.rawQuery('SELECT COUNT(*) as c FROM $table');
      return (result.first['c'] as num).toInt();
    }

    expect(await count('users'), 2);
    expect(await count('ponds'), 4);
    expect(await count('fish_stocks'), 5);
    expect(await count('feeding_schedules'), 5);
    expect(await count('water_quality_readings'), 12);
    expect(await count('maintenance_logs'), 5);
    expect(await count('chat_messages'), 4);
    expect(await count('announcements'), 3);
    expect(await count('diseases'), 6);
    expect(await count('symptoms'), 12);
  });

  test('UserRepository supports demo farmer/vet login, invalid password rejection, and registration', () async {
    final repo = UserRepository();

    final farmer = await repo.login(
      email: DatabaseHelper.demoFarmerEmail,
      password: DatabaseHelper.demoFarmerPassword,
    );
    expect(farmer, isNotNull);
    expect(farmer!.fullName, DatabaseHelper.demoFarmerName);
    expect(farmer.role, 'FARMER');

    final vet = await repo.login(
      email: DatabaseHelper.demoVetEmail,
      password: DatabaseHelper.demoVetPassword,
    );
    expect(vet, isNotNull);
    expect(vet!.role, 'VET');

    final bad = await repo.login(
      email: DatabaseHelper.demoFarmerEmail,
      password: 'wrong-password',
    );
    expect(bad, isNull);

    final registered = await repo.register(
      User(
        fullName: 'Test Farmer',
        email: 'newfarmer@example.com',
        password: 'secretPassword',
        role: 'FARMER',
      ),
    );
    expect(registered, isNotNull);
    expect(registered!.email, 'newfarmer@example.com');

    final allUsers = await repo.getAllUsers();
    expect(allUsers.length, 3);
  });

  test('Pond, Stock, Schedule, WaterQuality & Maintenance repositories persist CRUD in SQLite', () async {
    final pondRepo = PondRepository();
    final stockRepo = StockRepository();
    final scheduleRepo = ScheduleRepository();
    final wqRepo = WaterQualityRepository();
    final maintRepo = MaintenanceRepository();

    // Ponds
    final ponds = await pondRepo.getByFarmerId(DatabaseHelper.demoFarmerId);
    expect(ponds.length, 4);

    final createdPond = await pondRepo.addPond(
      Pond(
        name: 'West Test Tank',
        size: 100,
        depth: 1.2,
        location: 'West Wing',
        type: PondType.tank,
        farmerId: DatabaseHelper.demoFarmerId,
      ),
    );
    expect(createdPond.id, isNotNull);
    expect((await pondRepo.getByFarmerId(DatabaseHelper.demoFarmerId)).length, 5);

    // Stocks
    final addedStock = await stockRepo.addStock(
      FishStock(
        species: 'Rainbow Trout',
        quantity: 500,
        averageWeight: 0.3,
        source: 'Test Hatchery',
        costPerUnit: 0.4,
        pondId: createdPond.id!,
      ),
    );
    expect((await stockRepo.getByPondId(createdPond.id!)).length, 1);
    await stockRepo.deleteStock(addedStock.id!);
    expect((await stockRepo.getByPondId(createdPond.id!)), isEmpty);

    // Schedules (toggling active off should keep record visible)
    final addedSched = await scheduleRepo.addSchedule(
      FeedingSchedule(
        feedType: '3mm Floating Pellets',
        scheduleTime: '12:00',
        quantity: 6.5,
        frequency: 'Daily',
        active: true,
        pondId: createdPond.id!,
      ),
    );
    await scheduleRepo.updateSchedule(addedSched.copyWith(active: false));
    final fetchedScheds = await scheduleRepo.getByPondId(createdPond.id!);
    expect(fetchedScheds.length, 1);
    expect(fetchedScheds.first.active, isFalse);

    await scheduleRepo.deleteSchedule(addedSched.id!);
    expect(await scheduleRepo.getByPondId(createdPond.id!), isEmpty);

    // Water Quality
    await wqRepo.addReading(
      WaterQualityReading(
        pondId: createdPond.id!,
        ph: 7.3,
        temperature: 26.4,
        dissolvedOxygen: 6.8,
        ammonia: 0.02,
      ),
    );
    final latestWq = await wqRepo.getLatestByPondId(createdPond.id!);
    expect(latestWq, isNotNull);
    expect(latestWq!.ph, 7.3);

    // Maintenance
    final log = await maintRepo.addLog(
      MaintenanceLog(
        pondId: createdPond.id!,
        farmerId: DatabaseHelper.demoFarmerId,
        taskName: 'Check pump valve',
        category: 'Equipment',
      ),
    );
    await maintRepo.updateStatus(log.id!, 'Completed');
    final logs = await maintRepo.getByFarmerId(DatabaseHelper.demoFarmerId);
    expect(logs.firstWhere((l) => l.id == log.id).status, 'Completed');

    // Delete pond (soft delete)
    await pondRepo.deletePond(createdPond.id!);
    expect((await pondRepo.getByFarmerId(DatabaseHelper.demoFarmerId)).length, 4);
  });

  test('ChatRepository stores messages and auto-replies in demo mode, and DiagnosisRepository scores matches', () async {
    final chatRepo = ChatRepository();
    final annRepo = AnnouncementRepository();
    final diagRepo = DiagnosisRepository();

    await chatRepo.sendTextMessage(DatabaseHelper.demoFarmerId, 'What should I do if pH drops?');
    final msgs = await chatRepo.getMessages(DatabaseHelper.demoFarmerId);
    expect(msgs.length, 6); // 4 seeded + 1 farmer + 1 demo vet auto-reply
    expect(msgs.last.senderId, DatabaseHelper.demoVetId);
    expect(msgs.last.content!.toLowerCase(), contains('ph'));

    await annRepo.addAnnouncement(
      Announcement(
        title: 'Test Advisory',
        description: 'Monitor evening DO.',
        severity: 'medium',
        creatorName: DatabaseHelper.demoVetName,
      ),
    );
    expect((await annRepo.getAnnouncements()).length, 4);

    final symptoms = await diagRepo.getAllSymptoms();
    final whiteSpots = symptoms.firstWhere((s) => s.name == 'White spots');
    final matches = await diagRepo.diagnoseWithScores([whiteSpots.id!]);
    expect(matches, isNotEmpty);
    expect(matches.first.disease.name, contains('Ich'));
    expect(matches.first.matchedSymptoms, 1);

    // Reset restores baseline demo state
    await DatabaseHelper.instance.resetDemoData();
    expect((await chatRepo.getMessages(DatabaseHelper.demoFarmerId)).length, 4);
    expect((await annRepo.getAnnouncements()).length, 3);
  });
}
