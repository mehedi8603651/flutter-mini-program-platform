import 'package:mini_program_ui/mini_program_ui.dart';
import '../domain/operation.dart';

class CartRepository implements MpRepository {
  const CartRepository();
  @override
  MpResource get resource => const MpResource('cart', 'cart');
  MpAction change(String id, CartOperation op) =>
      resource.post({'id': id, 'op': op.name});
}
