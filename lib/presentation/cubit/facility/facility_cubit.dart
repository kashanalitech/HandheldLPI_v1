import 'package:bloc/bloc.dart';

import '../../../data/repositories/parking_repository.dart';
import 'FacilityState.dart';

class FacilityCubit extends Cubit<FacilityState> {
  final ParkingRepository parkingConfigRepository;

  FacilityCubit(this.parkingConfigRepository) : super(FacilityInitial());

  Future<void> loadFacilities() async {
    try {
      emit(FacilityLoading());
      final facilities = await parkingConfigRepository
          .downloadParkingConfig(false); // Example facility ID
      if (facilities != null) {
        emit(FacilityLoaded(facilities));
      }
    } catch (e) {
      emit(FacilityError(e.toString()));
    }
  }
}
