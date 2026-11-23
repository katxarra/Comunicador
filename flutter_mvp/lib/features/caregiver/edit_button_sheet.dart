import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../core/models/aac_board.dart';
import '../../core/models/aac_button.dart';
import '../../core/providers.dart';

class EditButtonSheet extends ConsumerStatefulWidget {
  const EditButtonSheet({super.key,required this.board,required this.positionIndex,this.button});
  final AacBoard board; final AacButton? button; final int positionIndex;
  @override ConsumerState<EditButtonSheet> createState()=>_EditButtonSheetState();
}
class _EditButtonSheetState extends ConsumerState<EditButtonSheet> {
  late final TextEditingController en,es,spEn,spEs;
  WordType type=WordType.noun; String icon='circle'; String? imagePath; int? target;
  @override void initState() {
    super.initState(); final b=widget.button;
    en=TextEditingController(text:b?.labelEn??''); es=TextEditingController(text:b?.labelEs??'');
    spEn=TextEditingController(text:b?.speechTextEn??''); spEs=TextEditingController(text:b?.speechTextEs??'');
    type=b?.wordType??WordType.noun; icon=b?.iconName??'circle'; imagePath=b?.customImagePath; target=b?.targetBoardId;
  }
  @override void dispose(){en.dispose();es.dispose();spEn.dispose();spEs.dispose();super.dispose();}
  Future<void> pick(ImageSource source) async {
    final file=await ImagePicker().pickImage(source:source,imageQuality:85,maxWidth:1200);
    if(file==null)return;
    final docs=await getApplicationDocumentsDirectory();
    final dir=Directory(p.join(docs.path,'aac_images')); await dir.create(recursive:true);
    final dest=File(p.join(dir.path,'button_${DateTime.now().microsecondsSinceEpoch}${p.extension(file.path)}'));
    await File(file.path).copy(dest.path); setState(()=>imagePath=dest.path);
  }
  Future<void> save() async {
    if(en.text.trim().isEmpty||es.text.trim().isEmpty)return;
    if(type==WordType.folder&&target==null)return;
    await ref.read(databaseProvider).saveButton(AacButton(
      id:widget.button?.id,boardId:widget.board.id!,positionIndex:widget.button?.positionIndex??widget.positionIndex,
      labelEn:en.text.trim(),labelEs:es.text.trim(),
      speechTextEn:spEn.text.trim().isEmpty?en.text.trim():spEn.text.trim(),
      speechTextEs:spEs.text.trim().isEmpty?es.text.trim():spEs.text.trim(),
      iconName:icon,customImagePath:imagePath,wordType:type,targetBoardId:type==WordType.folder?target:null,
    ));
    if(mounted)Navigator.pop(context);
  }
  @override Widget build(BuildContext context)=>Padding(
    padding:EdgeInsets.only(left:18,right:18,top:18,bottom:MediaQuery.of(context).viewInsets.bottom+18),
    child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text(widget.button==null?'Create button':'Edit button',style:Theme.of(context).textTheme.titleLarge),
      TextField(controller:en,decoration:const InputDecoration(labelText:'English label')),
      TextField(controller:es,decoration:const InputDecoration(labelText:'Spanish label')),
      TextField(controller:spEn,decoration:const InputDecoration(labelText:'English speech (optional)')),
      TextField(controller:spEs,decoration:const InputDecoration(labelText:'Spanish speech (optional)')),
      DropdownButtonFormField<WordType>(value:type,decoration:const InputDecoration(labelText:'Word type'),
        items:WordType.values.map((v)=>DropdownMenuItem(value:v,child:Text(v.name))).toList(),onChanged:(v)=>setState(()=>type=v??WordType.noun)),
      DropdownButtonFormField<String>(value:icon,decoration:const InputDecoration(labelText:'Built-in icon'),
        items:const ['person','favorite','home','school','restaurant','place','help','check-circle','circle']
          .map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>setState(()=>icon=v??'circle')),
      Wrap(spacing:8,children:[
        OutlinedButton.icon(onPressed:()=>pick(ImageSource.camera),icon:const Icon(Icons.camera_alt),label:const Text('Camera')),
        OutlinedButton.icon(onPressed:()=>pick(ImageSource.gallery),icon:const Icon(Icons.photo),label:const Text('Gallery')),
        if(imagePath!=null)TextButton(onPressed:()=>setState(()=>imagePath=null),child:const Text('Remove image')),
      ]),
      FilledButton(onPressed:save,child:const Text('Save')),
      if(widget.button?.id!=null)TextButton(onPressed:()async{
        await ref.read(databaseProvider).deleteButton(widget.button!.id!); if(mounted)Navigator.pop(context);
      },child:const Text('Delete')),
    ])),
  );
}
