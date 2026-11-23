import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/aac_board.dart';
import '../../core/models/aac_button.dart';
import '../../core/providers.dart';
import '../../core/services/backup_service.dart';
import '../caregiver/edit_button_sheet.dart';
import '../settings/settings_sheet.dart';
import 'widgets/speech_bar.dart';

class CommunicationScreen extends ConsumerStatefulWidget {
  const CommunicationScreen({super.key});
  @override ConsumerState<CommunicationScreen> createState()=>_CommunicationScreenState();
}
class _CommunicationScreenState extends ConsumerState<CommunicationScreen> {
  bool editMode=false;
  Timer? holdTimer;
  @override void initState(){super.initState();WidgetsBinding.instance.addPostFrameCallback((_)=>home());}
  @override void dispose(){holdTimer?.cancel();super.dispose();}
  Future<void> home() async {
    final b=await ref.read(databaseProvider).homeBoard();
    if(mounted)ref.read(currentBoardProvider.notifier).state=b;
  }
  Future<void> activate(AacButton? b,int slot) async {
    final board=ref.read(currentBoardProvider); if(board==null)return;
    if(editMode){
      await showModalBottomSheet(context:context,isScrollControlled:true,
        builder:(_)=>EditButtonSheet(board:board,button:b,positionIndex:slot));
      ref.invalidate(boardButtonsProvider(board.id!));return;
    }
    if(b==null)return;
    if(b.wordType==WordType.folder&&b.targetBoardId!=null){
      final next=await ref.read(databaseProvider).board(b.targetBoardId!);
      if(next!=null)ref.read(currentBoardProvider.notifier).state=next;
    } else {
      ref.read(speechSequenceProvider.notifier).state=[...ref.read(speechSequenceProvider),b];
    }
  }
  Future<void> unlock() async {
    if(editMode){setState(()=>editMode=false);return;}
    final c=TextEditingController();
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Caregiver unlock'),
      content:TextField(controller:c,keyboardType:TextInputType.number,maxLength:4,obscureText:true,
        decoration:const InputDecoration(labelText:'4-digit PIN')),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,c.text=='1234'),child:const Text('Unlock'))]));
    if(ok==true&&mounted)setState(()=>editMode=true);
  }
  Color wordColor(WordType t,bool adult){
    if(adult)return const Color(0xFF334155);
    switch(t){
      case WordType.pronoun:return const Color(0xFFFFF59D);
      case WordType.verb:return const Color(0xFFA5D6A7);
      case WordType.noun:return const Color(0xFFFFCC80);
      case WordType.adjective:return const Color(0xFF90CAF9);
      case WordType.social:return const Color(0xFFF48FB1);
      case WordType.folder:return const Color(0xFFFFE0A3);
    }
  }
  @override Widget build(BuildContext context) {
    final board=ref.watch(currentBoardProvider);
    final settings=ref.watch(appSettingsProvider);
    final spanish=ref.watch(languageProvider);
    final sequence=ref.watch(speechSequenceProvider);
    final data=board==null?const AsyncValue<List<AacButton>>.loading():ref.watch(boardButtonsProvider(board.id!));
    return Scaffold(body:SafeArea(child:Column(children:[
      Padding(padding:const EdgeInsets.symmetric(horizontal:6),child:Row(children:[
        IconButton.filledTonal(onPressed:home,icon:const Icon(Icons.home)),
        Expanded(child:Text(board?.name??'Ziovo AAC',style:Theme.of(context).textTheme.titleMedium)),
        IconButton(onPressed:()=>ref.read(languageProvider.notifier).state=!spanish,
          icon:Text(spanish?'🇪🇸':'🇬🇧',style:const TextStyle(fontSize:24))),
        IconButton(onPressed:()=>ref.read(appSettingsProvider.notifier).state=settings.copyWith(adultMode:!settings.adultMode),
          icon:Icon(settings.adultMode?Icons.child_care:Icons.dark_mode)),
        GestureDetector(onLongPress:()=>setState(()=>editMode=true),child:IconButton(
          onPressed:unlock,icon:Icon(editMode?Icons.lock_open:Icons.lock,color:editMode?Colors.orange:null))),
        IconButton(onPressed:()=>showModalBottomSheet(context:context,builder:(_)=>const SettingsSheet()),icon:const Icon(Icons.tune)),
      ])),
      const SpeechBar(),
      Expanded(child:board==null?const Center(child:CircularProgressIndicator()):data.when(
        loading:()=>const Center(child:CircularProgressIndicator()),
        error:(e,_)=>Center(child:Text('Database error: $e')),
        data:(buttons)=>LayoutBuilder(builder:(context,c){
          final cols=board.gridColumns, rows=(board.capacity/board.gridColumns).ceil();
          final gap=c.maxWidth<600?5.0:9.0;
          final w=(c.maxWidth-gap*(cols+1))/cols, h=(c.maxHeight-gap*(rows+1))/rows;
          final ratio=h>0?w/h:1.0;
          return GridView.builder(
            padding:EdgeInsets.all(gap),physics:const NeverScrollableScrollPhysics(),
            itemCount:board.capacity,
            gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount:cols,crossAxisSpacing:gap,mainAxisSpacing:gap,childAspectRatio:ratio),
            itemBuilder:(context,index){
              AacButton? b;
              for(final item in buttons){if(item.positionIndex==index){b=item;break;}}
              final active=b!=null&&sequence.isNotEmpty&&sequence.last.id==b.id;
              return GestureDetector(
                onTapDown:(_){
                  holdTimer?.cancel();
                  if(!settings.tapOnRelease&&settings.holdDelayMs>0)
                    holdTimer=Timer(Duration(milliseconds:settings.holdDelayMs),()=>activate(b,index));
                },
                onTapUp:(_){
                  if(settings.tapOnRelease||settings.holdDelayMs==0)activate(b,index);
                },
                onTapCancel:()=>holdTimer?.cancel(),
                child:Container(decoration:BoxDecoration(
                  color:b==null?Theme.of(context).colorScheme.surfaceContainerHighest:wordColor(b.wordType,settings.adultMode),
                  borderRadius:BorderRadius.circular(settings.adultMode?12:18),
                  border:Border.all(color:active?Theme.of(context).colorScheme.primary:Colors.black12,width:active?4:1)),
                  child:Stack(children:[
                    if(b!=null)Positioned.fill(child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
                      Expanded(child:Padding(padding:const EdgeInsets.all(5),child:b.customImagePath!=null&&File(b.customImagePath!).existsSync()
                        ?Image.file(File(b.customImagePath!),fit:BoxFit.contain)
                        :Icon(iconFor(b.iconName),size:settings.adultMode?30:46,color:Colors.black87))),
                      Padding(padding:const EdgeInsets.fromLTRB(2,0,2,6),child:Text(b.label(spanish),textAlign:TextAlign.center,maxLines:2,
                        style:TextStyle(color:Colors.black,fontWeight:FontWeight.bold,fontSize:settings.adultMode?13:17))),
                    ])) else if(editMode)const Center(child:Icon(Icons.add_circle_outline)),
                    if(b?.wordType==WordType.folder)const Positioned(right:4,top:3,child:Icon(Icons.folder,color:Colors.brown)),
                  ])),
              );
            });
        }),
      )),
      if(editMode)Padding(padding:const EdgeInsets.all(8),child:Column(children:[
        Row(children:[
          Expanded(child:OutlinedButton.icon(onPressed:()async{
            await BackupService(ref.read(databaseProvider)).exportBackup();
          },icon:const Icon(Icons.upload),label:const Text('Export ZIP'))),
          const SizedBox(width:8),
          Expanded(child:OutlinedButton.icon(onPressed:()async{
            try {
              final ok=await BackupService(ref.read(databaseProvider)).importBackup();
              if(ok&&mounted){await home();setState(()=>editMode=false);}
            } catch(e) {
              if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Restore failed: $e')));
            }
          },icon:const Icon(Icons.download),label:const Text('Import ZIP'))),
        ]),
        SizedBox(width:double.infinity,child:FilledButton(onPressed:()=>setState(()=>editMode=false),child:const Text('Finish editing'))),
      ])),
    ])));
  }
  IconData iconFor(String name){
    const icons=<String,IconData>{
      'person':Icons.person,'favorite':Icons.favorite,'add-circle':Icons.add_circle,
      'stop-circle':Icons.stop_circle,'directions-walk':Icons.directions_walk,'help':Icons.help,
      'check-circle':Icons.check_circle,'cancel':Icons.cancel,'restaurant':Icons.restaurant,
      'local-cafe':Icons.local_cafe,'mood':Icons.mood,'restaurant-menu':Icons.restaurant_menu,
      'person-outline':Icons.person_outline,'pan-tool':Icons.pan_tool,'priority-high':Icons.priority_high,
      'visibility':Icons.visibility,'sentiment-satisfied':Icons.sentiment_satisfied,
      'sentiment-dissatisfied':Icons.sentiment_dissatisfied,'shuffle':Icons.shuffle,
      'home':Icons.home,'school':Icons.school,'store':Icons.store,'bed':Icons.bed,
      'directions-car':Icons.directions_car,'place':Icons.place,'cake':Icons.cake,
      'eco':Icons.eco,'water-drop':Icons.water_drop,
    };
    return icons[name]??Icons.circle;
  }
}
