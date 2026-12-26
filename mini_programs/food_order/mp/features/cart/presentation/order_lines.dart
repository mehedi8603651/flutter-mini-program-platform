import 'package:mini_program_ui/mini_program_ui.dart';
import '../../../shared/components.dart';
import '../application/cart.dart';

MpNode orderLines(String key, {bool editable = false}) => stack([
  Mp.repeat(
    source: '{{backend.$key.data.items}}',
    itemKeyPath: 'id',
    itemTemplate: Mp.card(
      paddingAll: 12,
      child: stack([
        Mp.heading('{{item.name}}', size: 19),
        Mp.text('{{item.bn}}'),
        Mp.text('{{item.quantity}} × {{item.price}} = {{item.line}}'),
        if (editable) ...[
          Mp.row(
            children: [
              Mp.expanded(
                child: button('−', subtractItem('{{item.id}}'), light: true),
              ),
              Mp.sizedBox(width: 12),
              Mp.expanded(child: button('+', addItem('{{item.id}}'))),
            ],
          ),
          button('Remove', removeItem('{{item.id}}'), light: true),
        ],
      ]),
    ),
  ),
  Mp.heading('Total {{backend.$key.data.total}}', size: 22),
]);
