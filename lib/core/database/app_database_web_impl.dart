import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';

QueryExecutor openPlatformConnection() {
  return DatabaseConnection.delayed(
    Future(() async {
      final result = await WasmDatabase.open(
        databaseName: 'app_db',
        sqlite3Uri: Uri.parse('sqlite3.wasm'),
        driftWorkerUri: Uri.parse('drift_worker.js'),
      );

      if (result.missingFeatures.isNotEmpty) {
        // Log to console so we can see if OPFS is missing and it's using IndexedDB
        print('Using ${result.chosenImplementation} due to missing features: ${result.missingFeatures}');
      }

      return result.resolvedExecutor;
    }),
  );
}
