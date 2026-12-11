import '../../../core/api/paginated.dart';
import '../../../shared/models/dashboard.dart';
import '../../../shared/models/job.dart';
import '../../../shared/models/shipment.dart';
import '../../../shared/models/trip.dart';
import '../../../shared/models/user.dart';

/// Temporary preview IDs — never collide with live API rows.
const int kSampleEntityIdMin = 900001;

bool isSampleEntityId(int id) => id >= kSampleEntityIdMin;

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

Paginated<Shipment> sampleOpenShipments() {
  const items = <Shipment>[
    Shipment(
      id: 900001,
      reference: 'SHP-SAMPLE-104',
      pickupCity: 'Muscat',
      deliveryCity: 'Nizwa',
      status: 'published',
    ),
    Shipment(
      id: 900002,
      reference: 'SHP-SAMPLE-105',
      pickupCity: 'Sohar',
      deliveryCity: 'Muscat',
      status: 'published',
    ),
    Shipment(
      id: 900003,
      reference: 'SHP-SAMPLE-106',
      pickupCity: 'Salalah',
      deliveryCity: 'Duqm',
      status: 'published',
    ),
    Shipment(
      id: 900004,
      reference: 'SHP-SAMPLE-107',
      pickupCity: 'Ibri',
      deliveryCity: 'Muscat',
      status: 'published',
    ),
    Shipment(
      id: 900005,
      reference: 'SHP-SAMPLE-108',
      pickupCity: 'Sur',
      deliveryCity: 'Sohar',
      status: 'published',
    ),
  ];
  return Paginated<Shipment>(
    items: items,
    currentPage: 1,
    lastPage: 1,
    perPage: items.length,
    total: items.length,
  );
}

Paginated<TransportJob> sampleActiveJobs() {
  const items = <TransportJob>[
    TransportJob(
      id: 900011,
      reference: 'JOB-SAMPLE-221',
      status: 'pending_dispatch',
      shipment: Shipment(
        id: 900001,
        pickupCity: 'Muscat',
        deliveryCity: 'Nizwa',
      ),
    ),
    TransportJob(
      id: 900012,
      reference: 'JOB-SAMPLE-222',
      status: 'in_progress',
      shipment: Shipment(
        id: 900002,
        pickupCity: 'Sohar',
        deliveryCity: 'Muscat',
      ),
    ),
    TransportJob(
      id: 900013,
      reference: 'JOB-SAMPLE-223',
      status: 'in_progress',
      shipment: Shipment(
        id: 900003,
        pickupCity: 'Salalah',
        deliveryCity: 'Duqm',
      ),
    ),
    TransportJob(
      id: 900014,
      reference: 'JOB-SAMPLE-224',
      status: 'pending_dispatch',
      shipment: Shipment(
        id: 900004,
        pickupCity: 'Ibri',
        deliveryCity: 'Muscat',
      ),
    ),
  ];
  return Paginated<TransportJob>(
    items: items,
    currentPage: 1,
    lastPage: 1,
    perPage: items.length,
    total: items.length,
  );
}

Paginated<Trip> sampleTransitTrips() {
  const items = <Trip>[
    Trip(
      id: 900021,
      reference: 'TRP-SAMPLE-301',
      status: 'in_transit',
      pickupCity: 'Muscat',
      deliveryCity: 'Nizwa',
      driver: AppUser(id: 900031, name: 'Ahmed Al Lawati'),
    ),
    Trip(
      id: 900022,
      reference: 'TRP-SAMPLE-302',
      status: 'in_transit',
      pickupCity: 'Sohar',
      deliveryCity: 'Muscat',
      driver: AppUser(id: 900032, name: 'Said Al Hinai'),
    ),
    Trip(
      id: 900023,
      reference: 'TRP-SAMPLE-303',
      status: 'in_transit',
      pickupCity: 'Salalah',
      deliveryCity: 'Duqm',
      driver: AppUser(id: 900033, name: 'Khalid Al Busaidi'),
    ),
    Trip(
      id: 900024,
      reference: 'TRP-SAMPLE-304',
      status: 'in_transit',
      pickupCity: 'Sur',
      deliveryCity: 'Sohar',
      driver: AppUser(id: 900034, name: 'Yousuf Al Balushi'),
    ),
  ];
  return Paginated<Trip>(
    items: items,
    currentPage: 1,
    lastPage: 1,
    perPage: items.length,
    total: items.length,
  );
}

/// Simple weekly bars for sample density (UI preview only).
const List<double> sampleActivityBars = [0.35, 0.55, 0.42, 0.78, 0.62, 0.9, 0.7];
const List<String> sampleActivityLabels = ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
