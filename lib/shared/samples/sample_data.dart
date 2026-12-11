import '../../core/api/paginated.dart';
import '../../features/projects/data/project.dart';
import '../../features/projects/data/project_repository.dart';
import '../models/app_notification.dart';
import '../models/dashboard.dart';
import '../models/equipment.dart';
import '../models/invoice.dart';
import '../models/job.dart';
import '../models/payment.dart';
import '../models/quotation.dart';
import '../models/settlement.dart';
import '../models/shipment.dart';
import '../models/trip.dart';
import '../models/truck.dart';
import '../models/truck_type.dart';
import '../models/user.dart';
import '../models/wallet.dart';

/// Temporary preview IDs — never collide with live API rows.
const int kSampleEntityIdMin = 900001;
const String kSampleNotificationIdPrefix = 'sample-notif-';

bool isSampleEntityId(int id) => id >= kSampleEntityIdMin;

bool isSampleNotificationId(String id) =>
    id.startsWith(kSampleNotificationIdPrefix);

Paginated<T> samplePage<T>(List<T> items) {
  return Paginated<T>(
    items: items,
    currentPage: 1,
    lastPage: 1,
    perPage: items.length,
    total: items.length,
  );
}

bool isEmptyDashboardSnapshot(DashboardSnapshot data) {
  return data.shipmentsOpen == 0 &&
      data.shipmentsTotal == 0 &&
      data.quotationsPending == 0 &&
      data.jobsActive == 0 &&
      data.jobsPendingDispatch == 0 &&
      data.jobsCompleted == 0 &&
      data.tripsActive == 0 &&
      data.tripsUnassigned == 0 &&
      data.tripsInTransit == 0 &&
      data.paymentsPending == 0 &&
      data.paymentsCompletedAmount == 0 &&
      data.commissionAmount == 0 &&
      data.providerReceivable == 0 &&
      data.walletPending == 0 &&
      data.walletAvailable == 0 &&
      data.invoicesCount == 0 &&
      data.invoicesUnpaid == 0 &&
      data.settlementsPending == 0;
}

DashboardSnapshot sampleDashboardSnapshot() {
  return const DashboardSnapshot(
    shipmentsOpen: 12,
    shipmentsTotal: 48,
    quotationsPending: 5,
    jobsActive: 9,
    jobsPendingDispatch: 3,
    jobsCompleted: 27,
    tripsActive: 7,
    tripsUnassigned: 2,
    tripsInTransit: 4,
    paymentsPending: 3,
    paymentsCompletedAmount: 18450.75,
    commissionAmount: 920.5,
    providerReceivable: 6320.0,
    walletPending: 1450.0,
    walletAvailable: 8125.25,
    invoicesCount: 14,
    invoicesUnpaid: 4,
    settlementsPending: 2,
  );
}

const List<double> sampleActivityBars = [0.35, 0.55, 0.42, 0.78, 0.62, 0.9, 0.7];
const List<String> sampleActivityLabels = [
  'Sat',
  'Sun',
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
];

List<Shipment> sampleShipments() => const [
      Shipment(
        id: 900001,
        reference: 'SHP-SAMPLE-104',
        cargoType: 'General cargo',
        pickupCity: 'Muscat',
        deliveryCity: 'Nizwa',
        status: 'published',
        weightTons: 18,
      ),
      Shipment(
        id: 900002,
        reference: 'SHP-SAMPLE-105',
        cargoType: 'Building materials',
        pickupCity: 'Sohar',
        deliveryCity: 'Muscat',
        status: 'published',
        weightTons: 22,
      ),
      Shipment(
        id: 900003,
        reference: 'SHP-SAMPLE-106',
        cargoType: 'Containers',
        pickupCity: 'Salalah',
        deliveryCity: 'Duqm',
        status: 'quoted',
        weightTons: 28,
      ),
      Shipment(
        id: 900004,
        reference: 'SHP-SAMPLE-107',
        cargoType: 'Pallets',
        pickupCity: 'Ibri',
        deliveryCity: 'Muscat',
        status: 'published',
        weightTons: 12,
      ),
      Shipment(
        id: 900005,
        reference: 'SHP-SAMPLE-108',
        cargoType: 'Steel',
        pickupCity: 'Sur',
        deliveryCity: 'Sohar',
        status: 'awarded',
        weightTons: 30,
      ),
    ];

Shipment? sampleShipmentById(int id) {
  for (final item in sampleShipments()) {
    if (item.id == id) return item;
  }
  return null;
}

Paginated<Shipment> sampleShipmentsPage() => samplePage(sampleShipments());
Paginated<Shipment> sampleOpenShipments() => samplePage(
      sampleShipments()
          .where((item) => item.status == 'published')
          .toList(growable: false),
    );

List<Quotation> sampleQuotations() => [
      Quotation(
        id: 900041,
        reference: 'QUO-SAMPLE-501',
        shipmentRequestId: 900001,
        totalPrice: 1450,
        currency: 'OMR',
        truckCount: 2,
        truckTypeLabel: 'Flatbed',
        status: 'submitted',
        shipment: sampleShipments()[0],
      ),
      Quotation(
        id: 900042,
        reference: 'QUO-SAMPLE-502',
        shipmentRequestId: 900002,
        totalPrice: 980,
        currency: 'OMR',
        truckCount: 1,
        truckTypeLabel: 'Trailer',
        status: 'accepted',
        shipment: sampleShipments()[1],
      ),
      Quotation(
        id: 900043,
        reference: 'QUO-SAMPLE-503',
        shipmentRequestId: 900003,
        totalPrice: 2100,
        currency: 'OMR',
        truckCount: 3,
        truckTypeLabel: 'Tipper',
        status: 'submitted',
        shipment: sampleShipments()[2],
      ),
    ];

Quotation? sampleQuotationById(int id) {
  for (final item in sampleQuotations()) {
    if (item.id == id) return item;
  }
  return null;
}

Paginated<Quotation> sampleQuotationsPage() => samplePage(sampleQuotations());

List<TransportJob> sampleJobs() => [
      TransportJob(
        id: 900011,
        reference: 'JOB-SAMPLE-221',
        status: 'pending_dispatch',
        totalPrice: 1450,
        currency: 'OMR',
        shipment: sampleShipments()[0],
        trips: sampleUnassignedTrips(),
      ),
      TransportJob(
        id: 900012,
        reference: 'JOB-SAMPLE-222',
        status: 'in_progress',
        totalPrice: 980,
        currency: 'OMR',
        shipment: sampleShipments()[1],
        trips: [sampleTransitTripsList()[0]],
      ),
      TransportJob(
        id: 900013,
        reference: 'JOB-SAMPLE-223',
        status: 'in_progress',
        totalPrice: 2100,
        currency: 'OMR',
        shipment: sampleShipments()[2],
        trips: [sampleTransitTripsList()[1]],
      ),
      TransportJob(
        id: 900014,
        reference: 'JOB-SAMPLE-224',
        status: 'pending_dispatch',
        totalPrice: 760,
        currency: 'OMR',
        shipment: sampleShipments()[3],
        trips: const [],
      ),
    ];

TransportJob? sampleJobById(int id) {
  for (final item in sampleJobs()) {
    if (item.id == id) return item;
  }
  return null;
}

Paginated<TransportJob> sampleJobsPage() => samplePage(sampleJobs());
Paginated<TransportJob> sampleActiveJobs() => samplePage(
      sampleJobs()
          .where(
            (item) =>
                item.status == 'pending_dispatch' ||
                item.status == 'in_progress',
          )
          .toList(growable: false),
    );

List<AppUser> sampleDrivers() => const [
      AppUser(
        id: 900031,
        name: 'Ahmed Al Lawati',
        phone: '+96890000001',
        userType: 'driver',
        driverProfile: DriverProfile(
          id: 900031,
          licenseNumber: 'DL-99001',
          status: 'available',
        ),
      ),
      AppUser(
        id: 900032,
        name: 'Said Al Hinai',
        phone: '+96890000002',
        userType: 'driver',
        driverProfile: DriverProfile(
          id: 900032,
          licenseNumber: 'DL-99002',
          status: 'on_trip',
        ),
      ),
      AppUser(
        id: 900033,
        name: 'Khalid Al Busaidi',
        phone: '+96890000003',
        userType: 'driver',
        driverProfile: DriverProfile(
          id: 900033,
          licenseNumber: 'DL-99003',
          status: 'available',
        ),
      ),
      AppUser(
        id: 900034,
        name: 'Yousuf Al Riyami',
        phone: '+96890000004',
        userType: 'driver',
        driverProfile: DriverProfile(
          id: 900034,
          licenseNumber: 'DL-99004',
          status: 'available',
        ),
      ),
    ];

Paginated<AppUser> sampleDriversPage() => samplePage(sampleDrivers());

List<Trip> sampleUnassignedTrips() => const [
      Trip(
        id: 900025,
        reference: 'TRP-SAMPLE-305',
        status: 'unassigned',
        pickupCity: 'Muscat',
        deliveryCity: 'Nizwa',
        plannedWeightTons: 18,
      ),
      Trip(
        id: 900026,
        reference: 'TRP-SAMPLE-306',
        status: 'unassigned',
        pickupCity: 'Ibri',
        deliveryCity: 'Muscat',
        plannedWeightTons: 12,
      ),
    ];

List<Trip> sampleTransitTripsList() => [
      Trip(
        id: 900021,
        reference: 'TRP-SAMPLE-301',
        status: 'in_transit',
        pickupCity: 'Muscat',
        deliveryCity: 'Nizwa',
        plannedWeightTons: 18,
        driver: sampleDrivers()[0],
        truck: sampleTrucks()[0],
      ),
      Trip(
        id: 900022,
        reference: 'TRP-SAMPLE-302',
        status: 'in_transit',
        pickupCity: 'Sohar',
        deliveryCity: 'Muscat',
        plannedWeightTons: 22,
        driver: sampleDrivers()[1],
        truck: sampleTrucks()[1],
      ),
      Trip(
        id: 900023,
        reference: 'TRP-SAMPLE-303',
        status: 'in_transit',
        pickupCity: 'Salalah',
        deliveryCity: 'Duqm',
        plannedWeightTons: 28,
        driver: sampleDrivers()[2],
        truck: sampleTrucks()[2],
      ),
      Trip(
        id: 900024,
        reference: 'TRP-SAMPLE-304',
        status: 'in_transit',
        pickupCity: 'Sur',
        deliveryCity: 'Sohar',
        plannedWeightTons: 16,
        driver: sampleDrivers()[3],
        truck: sampleTrucks()[0],
      ),
    ];

List<Trip> sampleAllTrips() => [
      ...sampleTransitTripsList(),
      ...sampleUnassignedTrips(),
      const Trip(
        id: 900027,
        reference: 'TRP-SAMPLE-307',
        status: 'assigned',
        pickupCity: 'Muscat',
        deliveryCity: 'Sur',
        plannedWeightTons: 14,
      ),
    ];

Trip? sampleTripById(int id) {
  for (final item in sampleAllTrips()) {
    if (item.id == id) return item;
  }
  return null;
}

Paginated<Trip> sampleTripsPage() => samplePage(sampleAllTrips());
Paginated<Trip> sampleTransitTripsPage() =>
    samplePage(sampleTransitTripsList());
Paginated<Trip> sampleTransitTrips() => sampleTransitTripsPage();
Paginated<Trip> sampleUnassignedTripsPage() =>
    samplePage(sampleUnassignedTrips());

List<Truck> sampleTrucks() => const [
      Truck(
        id: 900051,
        plateNumber: '99001 D',
        type: 'flatbed',
        typeLabel: 'Flatbed',
        capacityTons: 25,
        status: 'available',
        make: 'Volvo',
        model: 'FH',
        year: 2021,
      ),
      Truck(
        id: 900052,
        plateNumber: '44556 A',
        type: 'trailer',
        typeLabel: 'Trailer',
        capacityTons: 30,
        status: 'assigned',
        make: 'Mercedes',
        model: 'Actros',
        year: 2020,
      ),
      Truck(
        id: 900053,
        plateNumber: '77889 B',
        type: 'tipper',
        typeLabel: 'Tipper',
        capacityTons: 20,
        status: 'available',
        make: 'MAN',
        model: 'TGX',
        year: 2019,
      ),
    ];

Truck? sampleTruckById(int id) {
  for (final item in sampleTrucks()) {
    if (item.id == id) return item;
  }
  return null;
}

Paginated<Truck> sampleTrucksPage() => samplePage(sampleTrucks());

List<EquipmentItem> sampleEquipment() => const [
      EquipmentItem(
        id: 900061,
        name: 'Ratchet straps set',
        type: 'securing',
        quantity: 12,
        status: 'available',
      ),
      EquipmentItem(
        id: 900062,
        name: 'Pallet jack',
        type: 'handling',
        quantity: 3,
        status: 'available',
        truckId: 900051,
        truckPlate: '99001 D',
      ),
      EquipmentItem(
        id: 900063,
        name: 'Tarpaulin cover',
        type: 'cover',
        quantity: 6,
        status: 'maintenance',
      ),
    ];

Paginated<EquipmentItem> sampleEquipmentPage() => samplePage(sampleEquipment());

List<TruckTypeOption> sampleTruckTypes() => const [
      TruckTypeOption(
        id: 900071,
        code: 'flatbed',
        name: 'Flatbed',
        nameAr: 'سطحة',
        canManage: true,
        sortOrder: 1,
      ),
      TruckTypeOption(
        id: 900072,
        code: 'trailer',
        name: 'Trailer',
        nameAr: 'مقطورة',
        canManage: true,
        sortOrder: 2,
      ),
      TruckTypeOption(
        id: 900073,
        code: 'tipper',
        name: 'Tipper',
        nameAr: 'قلاب',
        canManage: true,
        sortOrder: 3,
      ),
      TruckTypeOption(
        id: 900074,
        code: 'reefer',
        name: 'Reefer',
        nameAr: 'مبرّد',
        canManage: true,
        sortOrder: 4,
      ),
    ];

List<Project> sampleProjects() => const [
      Project(
        id: 900081,
        projectId: 'PRJ-SAMPLE-01',
        nameEn: 'Muscat Port Shuttle',
        nameAr: 'نقل ميناء مسقط',
        jobsCount: 4,
      ),
      Project(
        id: 900082,
        projectId: 'PRJ-SAMPLE-02',
        nameEn: 'Sohar Industrial Runs',
        nameAr: 'رحلات صحار الصناعية',
        jobsCount: 2,
      ),
      Project(
        id: 900083,
        projectId: 'PRJ-SAMPLE-03',
        nameEn: 'Salalah Supply Chain',
        nameAr: 'سلسلة إمداد صلالة',
        jobsCount: 3,
      ),
    ];

Project? sampleProjectById(int id) {
  for (final item in sampleProjects()) {
    if (item.id == id) return item;
  }
  return null;
}

Paginated<Project> sampleProjectsPage() => samplePage(sampleProjects());

ProjectDetails? sampleProjectDetailsById(int id) {
  final project = sampleProjectById(id);
  if (project == null) return null;
  return ProjectDetails(project: project, jobs: sampleJobs().take(3).toList());
}

List<Payment> samplePayments() => const [
      Payment(
        id: 900091,
        reference: 'PAY-SAMPLE-01',
        amount: 1450,
        providerAmount: 1305,
        commissionAmount: 145,
        currency: 'OMR',
        method: 'bank_transfer',
        status: 'completed',
      ),
      Payment(
        id: 900092,
        reference: 'PAY-SAMPLE-02',
        amount: 980,
        providerAmount: 882,
        commissionAmount: 98,
        currency: 'OMR',
        method: 'card',
        status: 'pending',
      ),
      Payment(
        id: 900093,
        reference: 'PAY-SAMPLE-03',
        amount: 2100,
        providerAmount: 1890,
        commissionAmount: 210,
        currency: 'OMR',
        method: 'bank_transfer',
        status: 'completed',
      ),
    ];

Paginated<Payment> samplePaymentsPage() => samplePage(samplePayments());

List<Invoice> sampleInvoices() => const [
      Invoice(
        id: 900101,
        reference: 'INV-SAMPLE-01',
        type: 'provider',
        amount: 1450,
        currency: 'OMR',
        status: 'paid',
      ),
      Invoice(
        id: 900102,
        reference: 'INV-SAMPLE-02',
        type: 'provider',
        amount: 980,
        currency: 'OMR',
        status: 'unpaid',
      ),
      Invoice(
        id: 900103,
        reference: 'INV-SAMPLE-03',
        type: 'provider',
        amount: 760,
        currency: 'OMR',
        status: 'unpaid',
      ),
    ];

Paginated<Invoice> sampleInvoicesPage() => samplePage(sampleInvoices());

List<Settlement> sampleSettlements() => const [
      Settlement(
        id: 900111,
        reference: 'SET-SAMPLE-01',
        amount: 4500,
        commissionAmount: 450,
        netAmount: 4050,
        currency: 'OMR',
        status: 'pending',
      ),
      Settlement(
        id: 900112,
        reference: 'SET-SAMPLE-02',
        amount: 3200,
        commissionAmount: 320,
        netAmount: 2880,
        currency: 'OMR',
        status: 'settled',
      ),
    ];

Paginated<Settlement> sampleSettlementsPage() =>
    samplePage(sampleSettlements());

Wallet sampleWallet() => const Wallet(
      id: 900121,
      currency: 'OMR',
      pendingBalance: 1450,
      availableBalance: 8125.25,
      reservedBalance: 500,
      lifetimeEarned: 42000,
      lifetimeWithdrawn: 28000,
      outstandingBalance: 6320,
    );

List<WalletTransaction> sampleWalletTransactions() => const [
      WalletTransaction(
        id: 900131,
        reference: 'WTX-SAMPLE-01',
        type: 'credit',
        amount: 1305,
        currency: 'OMR',
        description: 'Job settlement credit',
        jobReference: 'JOB-SAMPLE-221',
      ),
      WalletTransaction(
        id: 900132,
        reference: 'WTX-SAMPLE-02',
        type: 'debit',
        amount: 500,
        currency: 'OMR',
        description: 'Withdrawal request',
      ),
      WalletTransaction(
        id: 900133,
        reference: 'WTX-SAMPLE-03',
        type: 'credit',
        amount: 882,
        currency: 'OMR',
        description: 'Payment received',
        paymentReference: 'PAY-SAMPLE-02',
      ),
    ];

Paginated<WalletTransaction> sampleWalletTransactionsPage() =>
    samplePage(sampleWalletTransactions());

List<AppNotification> sampleNotifications() => const [
      AppNotification(
        id: '${kSampleNotificationIdPrefix}1',
        type: 'shipment',
        title: 'New shipment request',
        titleEn: 'New shipment request',
        titleAr: 'طلب شحنة جديد',
        body: 'SHP-SAMPLE-104 needs a quotation.',
        bodyEn: 'SHP-SAMPLE-104 needs a quotation.',
        bodyAr: 'SHP-SAMPLE-104 بحاجة إلى عرض سعر.',
        targetType: 'shipment',
        targetId: '900001',
        createdAt: '2026-12-10T08:00:00Z',
      ),
      AppNotification(
        id: '${kSampleNotificationIdPrefix}2',
        type: 'trip',
        title: 'Trip in transit',
        titleEn: 'Trip in transit',
        titleAr: 'رحلة قيد النقل',
        body: 'TRP-SAMPLE-301 left Muscat.',
        bodyEn: 'TRP-SAMPLE-301 left Muscat.',
        bodyAr: 'TRP-SAMPLE-301 غادرت مسقط.',
        targetType: 'trip',
        targetId: '900021',
        createdAt: '2026-12-10T09:30:00Z',
      ),
      AppNotification(
        id: '${kSampleNotificationIdPrefix}3',
        type: 'payment',
        title: 'Payment pending',
        titleEn: 'Payment pending',
        titleAr: 'دفعة معلقة',
        body: 'PAY-SAMPLE-02 awaits confirmation.',
        bodyEn: 'PAY-SAMPLE-02 awaits confirmation.',
        bodyAr: 'PAY-SAMPLE-02 بانتظار التأكيد.',
        targetType: 'payment',
        targetId: '900092',
        createdAt: '2026-12-09T16:00:00Z',
      ),
      AppNotification(
        id: '${kSampleNotificationIdPrefix}4',
        type: 'job',
        title: 'Dispatch needed',
        titleEn: 'Dispatch needed',
        titleAr: 'مطلوب تعيين',
        body: 'JOB-SAMPLE-221 has unassigned trips.',
        bodyEn: 'JOB-SAMPLE-221 has unassigned trips.',
        bodyAr: 'JOB-SAMPLE-221 بها رحلات غير معينة.',
        targetType: 'job',
        targetId: '900011',
        readAt: '2026-12-10T10:00:00Z',
        createdAt: '2026-12-09T12:00:00Z',
      ),
    ];

Paginated<AppNotification> sampleNotificationsPage() =>
    samplePage(sampleNotifications());

List<AppUser> sampleCompanyUsers() => const [
      AppUser(
        id: 900141,
        name: 'Ops Manager',
        email: 'ops.sample@movex.local',
        phone: '+96891110001',
        userType: 'provider_user',
        roles: ['operations'],
        roleLabels: ['Operations'],
      ),
      AppUser(
        id: 900142,
        name: 'Fleet Lead',
        email: 'fleet.sample@movex.local',
        phone: '+96891110002',
        userType: 'provider_user',
        roles: ['fleet'],
        roleLabels: ['Fleet'],
      ),
      AppUser(
        id: 900143,
        name: 'Finance Officer',
        email: 'finance.sample@movex.local',
        phone: '+96891110003',
        userType: 'provider_user',
        roles: ['finance'],
        roleLabels: ['Finance'],
      ),
    ];
