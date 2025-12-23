import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vegesea/cubits/chat_cubit/chat_cubit.dart';
import 'package:vegesea/models/message_model.dart';
import 'package:vegesea/shared/shared/app_localization.dart';
import 'package:vegesea/shared/shared/components/components.dart';

import '../../shared/shared/constants.dart';
import '../Auth/login.dart';
import '../Auth/register.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    // Fetch initial chat messages
    BlocProvider.of<ChatCubit>(context).getMyChat();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // Scroll to the bottom of the list
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final screenHeight = screenSize.height;
    final screenWidth = screenSize.width;
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(AppLocalizations.of(context).translate("live chat")),
      ),
      body: token == null
          ? Padding(
              padding: const EdgeInsets.all(16.0),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    defaultButton(
                      height: screenHeight * 0.059,
                      width: screenWidth * 0.5,
                      function: () async {
                        navigateTo(context, const ShopLoginScreen());
                      },
                      text: AppLocalizations.of(context).translate("login"),
                      isUpperCase: true,
                    ),
                    SizedBox(height: screenHeight * 0.015),
                    SizedBox(
                      width: screenWidth * 0.5,
                      height: screenHeight * 0.055,
                      child: DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border.all(color: kMainColor),
                            borderRadius: BorderRadius.circular(
                                CupertinoContextMenu.kOpenBorderRadius),
                          ),
                          child: TextButton(
                              onPressed: () {
                                navigateTo(context, const ShopRegisterScreen());
                              },
                              child: FittedBox(
                                fit: BoxFit.fill,
                                child: Text(
                                  AppLocalizations.of(context)
                                      .translate("create account"),
                                  style: GoogleFonts.poppins(
                                    textStyle: TextStyle(
                                        color: kMainColor,
                                        fontSize: screenWidth * 0.04,
                                        fontWeight: FontWeight.w900),
                                  ),
                                ),
                              ))),
                    ),
                  ],
                ),
              ),
            )
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  Expanded(
                    child: ChatMessageList(scrollController: _scrollController),
                  ),
                  ChatInputField(
                    textController: textController,
                    onSendMessage: () async {
                      final message =
                          SendMessageModel(message: textController.text);
                      await BlocProvider.of<ChatCubit>(context)
                          .sendMessageCubit(message);
                      await BlocProvider.of<ChatCubit>(context).getMyChat();
                      textController.clear();
                      _scrollToBottom(); // Scroll to bottom after sending a message
                    },
                  ),
                ],
              ),
            ),
    );
  }
}

class ChatMessageList extends StatelessWidget {
  final ScrollController scrollController;

  const ChatMessageList({required this.scrollController, super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChatCubit, ChatState>(
      builder: (context, state) {
        final chatCubit = BlocProvider.of<ChatCubit>(context);
        if (state is GetMyChatSuccess) {
          final messages = state.myChat.data!.messages ?? [];

          if (messages.isEmpty) {
            return const Center(child: Text("No messages yet."));
          }

          // Scroll to the bottom when messages are loaded
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (scrollController.hasClients) {
              scrollController
                  .jumpTo(scrollController.position.maxScrollExtent);
            }
          });

          return ListView.builder(
            controller: scrollController,
            itemCount: messages.length,
            itemBuilder: (context, index) {
              final message = messages[index];
              final isSender = message.adminId == null;

              return Align(
                alignment:
                    isSender ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  margin:
                      const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
                  decoration: BoxDecoration(
                    color: isSender ? kMainColor : Colors.grey[300],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    message.message ?? "Empty message",
                    style: TextStyle(
                        color: isSender ? Colors.white : Colors.black),
                  ),
                ),
              );
            },
          );
        } else if (state is GetMyChatFaluire) {
          return Center(child: Text("Error: ${state.errMessage}"));
        } else {
          // Display cached messages if state is loading and cached messages exist
          final cachedMessages = chatCubit.cachedMessages?.data?.messages ?? [];

          if (cachedMessages.isEmpty) {
            return const Center(child: Text("No messages yet."));
          }

          return ListView.builder(
            controller: scrollController,
            itemCount: cachedMessages.length,
            itemBuilder: (context, index) {
              final message = cachedMessages[index];
              final isSender = message.adminId == null;

              return Align(
                alignment:
                    isSender ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  margin:
                      const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
                  decoration: BoxDecoration(
                    color: isSender ? kMainColor : Colors.grey[300],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    message.message ?? "Empty message",
                    style: TextStyle(
                        color: isSender ? Colors.white : Colors.black),
                  ),
                ),
              );
            },
          );
        }
      },
    );
  }
}

class ChatInputField extends StatelessWidget {
  final TextEditingController textController;
  final VoidCallback onSendMessage;

  const ChatInputField({
    required this.textController,
    required this.onSendMessage,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(boxShadow: [
        BoxShadow(
          blurStyle: BlurStyle.outer,
          blurRadius: 2,
          offset: Offset.fromDirection(10),
        )
      ], borderRadius: BorderRadius.circular(32), color: Colors.white),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: textController,
              decoration:
                  const InputDecoration.collapsed(hintText: 'Say something...'),
            ),
          ),
          CircleAvatar(
            maxRadius: 25,
            backgroundColor: kMainColor,
            child: IconButton(
              icon: const Icon(
                Icons.send,
                color: Colors.white,
              ),
              onPressed: onSendMessage,
            ),
          ),
        ],
      ),
    );
  }
}
