part of '../../../mp_screen_renderer.dart';

const _componentFields={'textInput','textArea','stateTextField','searchInput','searchField','dropdown','radioGroup','checkbox','dateField','timeField','dateRangeField'};
String? _componentName(String type) => _componentFields.contains(type)?'input':switch(type){
 'button'||'iconButton'||'primaryButton'||'secondaryButton'=>'button',
 'bottomNavigationBar'||'tabBar'=>'navigation','card'=>'card','dialog'=>'dialog',_=>null};
const _componentKeys=<String,Set<String>>{
'button':{'backgroundColor','foregroundColor','pressedColor','disabledColor','focusedColor','borderColor','borderWidth','borderRadius','fontSize','minWidth','minHeight','padding'},
'card':{'backgroundColor','borderColor','borderWidth','borderRadius','padding'},
'navigation':{'indicatorColor','backgroundColor','selectedItemColor','unselectedItemColor','borderRadius','indicatorRadius','floating','vertical','scrollable','padding'},
'input':{'backgroundColor','textColor','cursorColor','hintColor','borderColor','focusedBorderColor','errorColor','labelColor','helperColor','selectionColor','indicatorColor','disabledColor','borderRadius','borderWidth','fontSize','padding'},
'dialog':{'backgroundColor','borderRadius','padding'}
};
const _fieldSlots={'prefix','suffix','helper','error','counter','selectedIndicator','unselectedIndicator'};
const _componentSlots=<String,Set<String>>{
 'button':{'child','disabledChild','loadingChild'},'card':{'header','footer'},
 'listTile':{'leading','title','subtitle','trailing'},
 'chip':{'child','selectedChild','leading','trailing'},'badge':{'child','anchor'},
 'alert':{'leading','content','actionChild'},'avatar':{'child'},
 'emptyState':{'illustration','content','actionChild'},
};

extension _MpComponentStyleValidation on MpScreenValidator {
 void _validateComponentStyle(String name,Map<String,dynamic> style,String path){
 final allowed=_componentKeys[name];
 if(allowed==null)_fail('Unknown component style.',path:path);
 _validateObjectKeys(style,allowed,path:path);
 for(final e in style.entries){
 final key=e.key,value=e.value;
 final loc='$path.$key';
 if(key=='padding'){
 if(value is! Map<String,dynamic>)_fail('Expected insets.',path:loc);
 _validateObjectKeys(value,{'left','right','bottom','top'},path:loc);
 for(final v in value.values){_boundedNumber(v,path:loc,minimum:0,maximum:4096);}
 }else if(value is String && _MpBindingResolver.isSingleBindingExpression(value)){
 continue;
 }else if(key.endsWith('Color')){
 _themeTypographyColor(value,path:loc);
 }else if(const {'vertical','scrollable','floating'}.contains(key)){
 if(value is! bool)_fail('Expected boolean.',path:loc);
 }else{
 _boundedNumber(value,path:loc,minimum:key=='fontSize'?0.1:0,maximum:4096);
 }
 }
 }

 Map<String,dynamic> _takePresentation(String type,Map<String,dynamic> props,String path,int depth,_MpValidationState state){
 final result=<String,dynamic>{};
 final name=_componentName(type);
 if(name!=null && props.containsKey('componentStyle')){
 final style=props.remove('componentStyle');
 if(style is! Map<String,dynamic>)_fail('Expected component style.',path:path);
 _validateComponentStyle(name,style,'$path.componentStyle');
 result['componentStyle']=style;
 }
 final slots=props['slots'];
 if(slots!=null){
 final allowed=<String>{...?_componentSlots[type],if(name=='input')..._fieldSlots};
 if(name=='navigation' && props['items'] is List){
 allowed.add('centerAction');
 for(var i=0;i<math.min(8,(props['items'] as List).length);i++){allowed.addAll(['item$i','selected$i']);}
 }
 if(type=='dropdown'&&props['options'] is List){
 for(var i=0;i<(props['options'] as List).length;i++){allowed.add('option$i');}
 }
 if(allowed.isEmpty||slots is! Map<String,dynamic>)_fail('Unexpected slots.',path:path);
 _validateObjectKeys(slots,allowed,path:'$path.slots');
 final parsed=<String,_MpNode>{};
 for(final e in slots.entries){
 if(e.value is! Map<String,dynamic>)_fail('Expected slot node.',path:'$path.slots.${e.key}');
 parsed[e.key]=_parseNode(e.value as Map<String,dynamic>,path:'$path.slots.${e.key}',depth:depth+1,state:state);
 }
 result['slots']=parsed;
 props.remove('slots');
 }
 for(final key in [if(name=='input')...['fieldEnabled','readOnly'],if(type=='chip')'selected',if(type=='button')'loading']){
 if(props.containsKey(key))result[key]=_requiredBooleanOrBindingValue(props.remove(key),path:'$path.$key');
 }
 if(type=='button'){
 if(props.containsKey('preventDuplicate'))result['preventDuplicate']=_optionalBool(props.remove('preventDuplicate'),path:path)??true;
 if(props.containsKey('semanticLabel')){result['semanticLabel']=_requiredString(props,'semanticLabel',path:path);props.remove('semanticLabel');}
 final custom=slots is Map && slots.containsKey('child');
 if(custom==props.containsKey('label'))_fail('Supply either child or label.',path:path);
 }
 if(name=='input'&&props.containsKey('fieldAction')){
 if(!const {'done','next','previous','search','send','newline'}.contains(props['fieldAction']))_fail('Invalid input action.',path:path);
 result['fieldAction']=props.remove('fieldAction');
 }
 if(type=='progress'){
 if(props.containsKey('circular'))result['circular']=_optionalBool(props.remove('circular'),path:path)??false;
 if(props.containsKey('progressColor'))result['progressColor']=_themeTypographyColor(props.remove('progressColor'),path:path);
 }
 if(type=='badge'&&props.containsKey('badgePosition')){
 if(!const {'topLeft','topRight','bottomLeft','bottomRight'}.contains(props['badgePosition']))_fail('Invalid badge position.',path:path);
 result['badgePosition']=props.remove('badgePosition');
 }
 for(final key in [if(type=='grid')...['childAspectRatio','maxItemExtent','runSpacing'],if(type=='avatar')'customRadius',if(type=='progress')...['thickness','size']]){
 if(props.containsKey(key))result[key]=_boundedNumber(props.remove(key),path:'$path.$key',minimum:key=='runSpacing'||key=='customRadius'?0:0.1,maximum:4096);
 }
 return result;
 }
}
