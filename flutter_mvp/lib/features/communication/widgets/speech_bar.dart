import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers.dart';

class SpeechBar extends ConsumerWidget {
  const SpeechBar({super.key});
  @override Widget build(BuildContext context, WidgetRef ref) {
    final words=ref.watch(speechSequenceProvider);
    final spanish=ref.watch(languageProvider);
    final active=ref.watch(speakingIndexProvider);
    final tts=ref.read(ttsProvider);
    Future<void> speak() async {
      for (var i=0;i<words.length;i++) {
        ref.read(speakingIndexProvider.notifier).state=i;
        await tts.speak(words[i].speech(spanish),spanish:spanish);
      }
      ref.read(speakingIndexProvider.notifier).state=null;
    }
    return Container(
      height: MediaQuery.of(context).size.height*.19,
      margin: const EdgeInsets.fromLTRB(8,2,8,7),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Row(children:[
        Expanded(child: GestureDetector(
          onTap: speak,
          child: words.isEmpty
            ? Center(child: Text(spanish?'Toca los símbolos para crear un mensaje':'Tap symbols to build a message'))
            : SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children:[
                for(var i=0;i<words.length;i++)
                  Padding(padding: const EdgeInsets.symmetric(horizontal:3), child: Chip(
                    backgroundColor: active==i?Theme.of(context).colorScheme.primaryContainer:null,
                    label: Text(words[i].label(spanish),style: TextStyle(fontWeight:active==i?FontWeight.bold:FontWeight.w600)),
                  )),
              ])),
        )),
        Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children:[
          _Action(icon:Icons.volume_up,label:spanish?'Hablar':'Speak',onTap:speak),
          _Action(icon:Icons.backspace,label:spanish?'Borrar':'Backspace',onTap:(){
            final s=ref.read(speechSequenceProvider);
            if(s.isNotEmpty)ref.read(speechSequenceProvider.notifier).state=s.sublist(0,s.length-1);
          }),
          _Action(icon:Icons.delete_sweep,label:spanish?'Limpiar':'Clear',onTap:(){
            ref.read(speechSequenceProvider.notifier).state=[];
            ref.read(speakingIndexProvider.notifier).state=null;
            tts.stop();
          }),
        ]),
      ]),
    );
  }
}
class _Action extends StatelessWidget {
  const _Action({required this.icon,required this.label,required this.onTap});
  final IconData icon; final String label; final VoidCallback onTap;
  @override Widget build(BuildContext context)=>Expanded(child:TextButton.icon(
    onPressed:onTap,icon:Icon(icon),label:Text(label,maxLines:1,overflow:TextOverflow.ellipsis)));
}
