/// Client for the TroSky backend: the HTTP client, DTOs and repositories,
/// with mock twins for `API_MODE=mock`.
library;

export 'src/client/api_client.dart';
export 'src/client/interceptors.dart';
export 'src/client/server_wake.dart';
export 'src/dto/auth_dto.dart';
export 'src/dto/booking_dto.dart';
export 'src/dto/driver_dto.dart';
export 'src/dto/driver_trip_dto.dart';
export 'src/dto/favourite_place_dto.dart';
export 'src/dto/fleet_dto.dart';
export 'src/dto/notification_dto.dart';
export 'src/dto/paginated.dart';
export 'src/dto/payment_dto.dart';
export 'src/dto/route_dto.dart';
export 'src/dto/safety_dto.dart';
export 'src/dto/ticket_dto.dart';
export 'src/dto/tracking_dto.dart';
export 'src/dto/user_dto.dart';
export 'src/boarding_code.dart';
export 'src/mock/mock_boarding_code.dart';
export 'src/mock/mock_backend.dart';
export 'src/mock/mock_fleet_world.dart';
export 'src/mock/mock_repositories.dart';
export 'src/repositories/auth_repository.dart';
export 'src/repositories/booking_repository.dart';
export 'src/repositories/driver_repository.dart';
export 'src/repositories/fleet_repository.dart';
export 'src/repositories/notification_repository.dart';
export 'src/repositories/payment_repository.dart';
export 'src/repositories/route_repository.dart';
export 'src/repositories/safety_repository.dart';
export 'src/repositories/ticket_repository.dart';
export 'src/repositories/tracking_repository.dart';
export 'src/repositories/user_repository.dart';
