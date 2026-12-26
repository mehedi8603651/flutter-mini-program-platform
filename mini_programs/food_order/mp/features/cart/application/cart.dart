import 'package:mini_program_ui/mini_program_ui.dart';
import '../data/cart_repository.dart';
import '../domain/operation.dart';

const cartRepository = CartRepository();
MpAction addItem(String id) => cartRepository.change(id, CartOperation.add);
MpAction subtractItem(String id) =>
    cartRepository.change(id, CartOperation.subtract);
MpAction removeItem(String id) =>
    cartRepository.change(id, CartOperation.remove);

class CheckoutCubit extends MpCubit {
  CheckoutCubit() : super(namespace: 'local.checkout');
  late final ready = field<bool>('ready', initialValue: false);
  MpAction addressSaved() => emit(ready, true);
}

final checkoutCubit = CheckoutCubit();
