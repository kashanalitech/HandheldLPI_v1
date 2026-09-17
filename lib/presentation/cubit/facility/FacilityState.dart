import 'package:equatable/equatable.dart';
import '../../../data/models/parking_config_model.dart';

// Facility States
abstract class FacilityState extends Equatable {
  const FacilityState();

  @override
  List<Object> get props => [];
}

class FacilityInitial extends FacilityState {}

class FacilityLoading extends FacilityState {}

class FacilityLoaded extends FacilityState {
  final List<ParkingConfigModel> facilityConfig;

  FacilityLoaded(this.facilityConfig);

  @override
  List<Object> get props => [facilityConfig];
}

class FacilityError extends FacilityState {
  final String error;

  FacilityError(this.error);

  @override
  List<Object> get props => [error];
}
