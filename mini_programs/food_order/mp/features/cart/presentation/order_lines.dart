import 'package:mini_program_ui/mini_program_ui.dart';
import '../../../shared/components.dart';
import '../application/cart.dart';

MpNode orderLines(String key, {bool editable = false}) => stack([
  MpRepeat(
    source: '{{backend.$key.data.items}}',
    itemKeyPath: 'id',
    itemTemplate: MpCard(
      paddingAll: 12,
      child: stack([
        MpHeading('{{item.name}}', fontSize: 19),
        MpText('{{item.bn}}'),
        MpText('{{item.quantity}} × {{item.price}} = {{item.line}}'),
        if (editable) ...[
          MpRow(
            children: [
              MpExpanded(
                child: button('−', subtractItem('{{item.id}}'), light: true),
              ),
              MpSizedBox(width: 12),
              MpExpanded(child: button('+', addItem('{{item.id}}'))),
            ],
          ),
          button('Remove', removeItem('{{item.id}}'), light: true),
        ],
      ]),
    ),
  ),
  MpHeading('Total {{backend.$key.data.total}}', fontSize: 22),
]);
