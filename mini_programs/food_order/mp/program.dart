import 'package:mini_program_ui/mini_program_ui.dart';
import 'screens/food_order_cart.dart';
import 'screens/food_order_home.dart';

final miniProgram = MpProgram(
  screens: {
    'food_order_home': buildFoodOrderHome,
    'meals': () => menuPage('meals', 'Meals'),
    'drinks': () => menuPage('drinks', 'Drinks'),
    'details': details,
    'food_order_cart': buildFoodOrderCart,
    'checkout': checkout,
    'receipt': receipt,
    'status': status,
  },
);
