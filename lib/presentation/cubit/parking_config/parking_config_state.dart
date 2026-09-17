import 'package:equatable/equatable.dart';
import '../../../data/models/parking_config_model.dart';

abstract class ParkingConfigState extends Equatable {
  const ParkingConfigState();

  @override
  List<Object> get props => [];
}

class ParkingConfigInitial extends ParkingConfigState {}

class ParkingConfigLoading extends ParkingConfigState {}

class ParkingConfigLoaded extends ParkingConfigState {
  final ParkingConfigModel facilityConfig;
  final Level? initialLevel;
  final Area? initialArea;
  final RowData initialRow;
  final List<Area> areas;
  final List<RowData> rows;

  ParkingConfigLoaded(this.facilityConfig, this.initialLevel, this.initialArea,
      this.initialRow, this.areas, this.rows);

  @override
  List<Object> get props => [
        facilityConfig,
        initialLevel ?? "",
        initialArea ?? "",
        initialRow,
        areas,
        rows
      ];
}

class ParkingConfigError extends ParkingConfigState {
  final String error;

  ParkingConfigError(this.error);

  @override
  List<Object> get props => [error];
}
