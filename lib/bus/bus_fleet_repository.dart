import 'package:flutter/foundation.dart';

class BusRecord {
  BusRecord({
    required this.id,
    required this.number,
    required this.name,
    required this.model,
    required this.capacity,
    required this.fuelType,
    this.registration = '',
    this.chassis = '',
    this.engine = '',
    this.status = 'Active',
    this.brand = '',
    this.manufacturingYear,
    this.registrationDate,
    this.insuranceExpiry,
    this.fitnessExpiry,
    this.permitExpiry,
    this.pollutionExpiry,
    this.currentOdometer = 0,
    this.fuelTankCapacity = 0,
    this.purchasePrice = 0,
    this.purchaseDate,
    this.photo,
    this.documents = const [],
  });

  final String id;
  final String number;
  final String name;
  final String model;
  final int capacity;
  final String fuelType;
  final String registration;
  final String chassis;
  final String engine;
  String status;
  final String brand;
  final int? manufacturingYear;
  final DateTime? registrationDate;
  final DateTime? insuranceExpiry;
  final DateTime? fitnessExpiry;
  final DateTime? permitExpiry;
  final DateTime? pollutionExpiry;
  final double currentOdometer;
  final double fuelTankCapacity;
  final double purchasePrice;
  final DateTime? purchaseDate;
  final String? photo;
  final List<String> documents;
}

class DriverRecord {
  DriverRecord({
    required this.id,
    required this.name,
    required this.mobile,
    required this.license,
    this.status = 'Active',
  });
  final String id;
  final String name;
  final String mobile;
  final String license;
  String status;
}

class BusAssignment {
  BusAssignment({
    required this.id,
    required this.busId,
    required this.primaryDriverId,
    this.backupDriverId,
    this.route = '',
    this.startDate,
    this.active = true,
    this.endDate,
  });
  final String id;
  final String busId;
  final String primaryDriverId;
  final String? backupDriverId;
  final String route;
  final DateTime? startDate;
  bool active;
  final DateTime? endDate;
}

class FuelEntry {
  FuelEntry({
    required this.id,
    required this.busId,
    required this.driverName,
    required this.quantity,
    required this.rate,
    required this.odometer,
    this.station = '',
    this.stationLocation = '',
    this.paymentMode = 'Cash',
    this.filledBy = '',
    this.tankType = 'Full Tank',
    this.remarks = '',
    this.bill,
    this.date,
  });
  final String id;
  final String busId;
  final String driverName;
  final double quantity;
  final double rate;
  final double odometer;
  final String station;
  final String stationLocation;
  final String paymentMode;
  final String filledBy;
  final String tankType;
  final String remarks;
  final String? bill;
  final DateTime? date;
  double get total => quantity * rate;
}

class MaintenanceRecord {
  MaintenanceRecord({
    required this.id,
    required this.busId,
    required this.date,
    required this.type,
    required this.description,
    required this.workshop,
    required this.amount,
    required this.odometer,
    this.nextServiceDate,
    this.nextServiceKm,
    this.bill,
    this.remarks = '',
  });
  final String id;
  final String busId;
  final DateTime date;
  final String type;
  final String description;
  final String workshop;
  final double amount;
  final double odometer;
  final DateTime? nextServiceDate;
  final double? nextServiceKm;
  final String? bill;
  final String remarks;
}

class DocumentRecord {
  DocumentRecord({
    required this.id,
    required this.busId,
    required this.name,
    this.expiryDate,
    this.file,
    this.remarks = '',
  });
  final String id;
  final String busId;
  final String name;
  final DateTime? expiryDate;
  final String? file;
  final String remarks;
}

class BusFleetRepository extends ChangeNotifier {
  BusFleetRepository._();
  static final BusFleetRepository instance = BusFleetRepository._();

  final List<BusRecord> buses = [];
  final List<DriverRecord> drivers = [];
  final List<BusAssignment> assignments = [];
  final List<FuelEntry> fuelEntries = [];
  final List<MaintenanceRecord> maintenanceRecords = [];
  final List<DocumentRecord> documents = [];

  void seed() {
    if (buses.isNotEmpty) return;
    buses.addAll([
      BusRecord(id: 'b1', number: 'RJ-XX-1234', name: 'City Express', model: 'Tata Intra', brand: 'Tata', capacity: 40, fuelType: 'Diesel', registration: 'AB 12 CX 3456', status: 'Active', currentOdometer: 25300, fuelTankCapacity: 60, purchasePrice: 1200000),
      BusRecord(id: 'b2', number: 'RJ-XX-5678', name: 'Suburban', model: 'Ashok Leyland', brand: 'Ashok Leyland', capacity: 35, fuelType: 'Diesel', registration: 'AB 12 CX 7890', status: 'Active', currentOdometer: 18900, fuelTankCapacity: 55, purchasePrice: 1100000),
    ]);
    drivers.addAll([
      DriverRecord(id: 'd1', name: 'Ramesh Kumar', mobile: '9876543210', license: 'DL-012345', status: 'Active'),
      DriverRecord(id: 'd2', name: 'Suresh Singh', mobile: '9876543211', license: 'DL-067890', status: 'Active'),
    ]);
    assignments.add(BusAssignment(id: 'a1', busId: 'b1', primaryDriverId: 'd1', route: 'Route 1', startDate: DateTime.now(), active: true));
    fuelEntries.add(FuelEntry(id: 'f1', busId: 'b1', driverName: 'Ramesh Kumar', quantity: 50, rate: 90, odometer: 25000, station: 'HP Pump', stationLocation: 'Ramseen', paymentMode: 'Cash', tankType: 'Full Tank', date: DateTime.now().subtract(const Duration(days: 2))));
    fuelEntries.add(FuelEntry(id: 'f2', busId: 'b1', driverName: 'Ramesh Kumar', quantity: 40, rate: 92, odometer: 25300, station: 'IOCL', stationLocation: 'Ramseen', paymentMode: 'Cash', tankType: 'Full Tank', date: DateTime.now()));
    maintenanceRecords.add(MaintenanceRecord(id: 'm1', busId: 'b1', date: DateTime.now().subtract(const Duration(days: 30)), type: 'Service', description: 'Oil change and filter', workshop: 'City Service Centre', amount: 2500, odometer: 25000, nextServiceDate: DateTime.now().add(const Duration(days: 60)), nextServiceKm: 27000, remarks: 'Routine service'));
  }

  BusRecord? busById(String id) {
    try { return buses.firstWhere((b) => b.id == id); } catch (_) { return null; }
  }

  DriverRecord? driverById(String id) {
    try { return drivers.firstWhere((d) => d.id == id); } catch (_) { return null; }
  }

  BusAssignment? assignmentForBus(String busId) {
    try { return assignments.firstWhere((a) => a.busId == busId && a.active); } catch (_) { return null; }
  }

  String driverNameForBus(String busId) {
    final a = assignmentForBus(busId);
    if (a == null) return 'Unassigned';
    final d = driverById(a.primaryDriverId);
    return d?.name ?? 'Unassigned';
  }

  List<FuelEntry> fuelForBus(String busId) =>
      fuelEntries.where((f) => f.busId == busId).toList()
        ..sort((a, b) => (b.date ?? DateTime(0)).compareTo(a.date ?? DateTime(0)));

  double totalFuelExpense(String busId) =>
      fuelForBus(busId).fold<double>(0, (s, f) => s + f.total);

  double totalFuelQty(String busId) =>
      fuelForBus(busId).fold<double>(0, (s, f) => s + f.quantity);

  double? averageMileage(String busId) {
    final list = fuelForBus(busId);
    if (list.length < 2) return null;
    final sorted = [...list]..sort((a, b) => (a.date ?? DateTime(0)).compareTo(b.date ?? DateTime(0)));
    final dist = sorted.last.odometer - sorted.first.odometer;
    final qty = sorted.fold<double>(0, (s, f) => s + f.quantity) - sorted.first.quantity;
    if (qty <= 0 || dist <= 0) return null;
    return dist / qty;
  }

  double? monthlyMileage(String busId, int year, int month) {
    final list = fuelForBus(busId).where((f) => f.date != null && f.date!.year == year && f.date!.month == month).toList();
    if (list.length < 2) return null;
    list.sort((a, b) => (a.date ?? DateTime(0)).compareTo(b.date ?? DateTime(0)));
    final dist = list.last.odometer - list.first.odometer;
    final qty = list.fold<double>(0, (s, f) => s + f.quantity);
    if (qty <= 0 || dist <= 0) return null;
    return dist / qty;
  }

  List<MaintenanceRecord> maintenanceForBus(String busId) =>
      maintenanceRecords.where((m) => m.busId == busId).toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  double totalMaintenanceExpense(String busId) =>
      maintenanceForBus(busId).fold<double>(0, (s, m) => s + m.amount);

  List<DocumentRecord> documentsForBus(String busId) =>
      documents.where((d) => d.busId == busId).toList();

  void addBus(BusRecord b) { buses.add(b); notifyListeners(); }
  void editBus(String id, BusRecord b) {
    final idx = buses.indexWhere((e) => e.id == id);
    if (idx >= 0) buses[idx] = b;
    notifyListeners();
  }
  void deleteBus(String id) {
    buses.removeWhere((b) => b.id == id);
    assignments.removeWhere((a) => a.busId == id);
    fuelEntries.removeWhere((f) => f.busId == id);
    maintenanceRecords.removeWhere((m) => m.busId == id);
    documents.removeWhere((d) => d.busId == id);
    notifyListeners();
  }
  void addDriver(DriverRecord d) { drivers.add(d); notifyListeners(); }
  void editDriver(String id, DriverRecord d) {
    final idx = drivers.indexWhere((e) => e.id == id);
    if (idx >= 0) drivers[idx] = d;
    notifyListeners();
  }
  void deleteDriver(String id) {
    drivers.removeWhere((d) => d.id == id);
    assignments.removeWhere((a) => a.primaryDriverId == id);
    notifyListeners();
  }
  void addAssignment(BusAssignment a) {
    for (final x in assignments) {
      if (x.busId == a.busId && x.active) x.active = false;
    }
    assignments.add(a); notifyListeners();
  }
  void endAssignment(String id) {
    final idx = assignments.indexWhere((a) => a.id == id);
    if (idx >= 0) {
      final old = assignments[idx];
      assignments[idx] = BusAssignment(
        id: old.id,
        busId: old.busId,
        primaryDriverId: old.primaryDriverId,
        backupDriverId: old.backupDriverId,
        route: old.route,
        startDate: old.startDate,
        active: false,
        endDate: DateTime.now(),
      );
    }
    notifyListeners();
  }
  void addFuel(FuelEntry f) { fuelEntries.add(f); notifyListeners(); }
  void editFuel(String id, FuelEntry f) {
    final idx = fuelEntries.indexWhere((e) => e.id == id);
    if (idx >= 0) fuelEntries[idx] = f;
    notifyListeners();
  }
  void deleteFuel(String id) { fuelEntries.removeWhere((e) => e.id == id); notifyListeners(); }
  void addMaintenance(MaintenanceRecord m) { maintenanceRecords.add(m); notifyListeners(); }
  void editMaintenance(String id, MaintenanceRecord m) {
    final idx = maintenanceRecords.indexWhere((e) => e.id == id);
    if (idx >= 0) maintenanceRecords[idx] = m;
    notifyListeners();
  }
  void deleteMaintenance(String id) { maintenanceRecords.removeWhere((m) => m.id == id); notifyListeners(); }
  void addDocument(DocumentRecord d) { documents.add(d); notifyListeners(); }
  void deleteDocument(String id) { documents.removeWhere((d) => d.id == id); notifyListeners(); }
}
