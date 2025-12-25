import 'package:bloc/bloc.dart';
import 'package:pusher_channels_flutter/pusher_channels_flutter.dart';
import 'package:vegesea/models/message_model.dart';
import 'package:vegesea/services/chat_services.dart';

import '../../shared/shared/Network/end_points.dart';

part 'chat_state.dart';

class ChatCubit extends Cubit<ChatState> {
  late PusherChannelsFlutter pusher;
  late PusherChannel channel;
  MessageModel? cachedMessages; // Variable to store cached messages

  ChatCubit() : super(ChatInitial()) {
    _initPusher();
  }

  void _initPusher() async {
    pusher = PusherChannelsFlutter.getInstance();

    try {
      await pusher.init(
        apiKey: "4250082417d7779da2b1", // Replace with your Pusher app key
        cluster: "eu", // Replace with your Pusher cluster
        authEndpoint: "$BASE_URL/chat",
        onConnectionStateChange: (currentState, previousState) {
          print("Pusher connection state: $currentState");
          if (currentState == 'DISCONNECTED') {
            emit(ChatErrorState(errMessage: "Pusher disconnected"));
          }
        },
        onError: (message, code, error) {
          print("Pusher error: $message");
          emit(ChatErrorState(errMessage: "Pusher error: $message"));
        },
      );

      await pusher.connect();
      print("Pusher connected successfully!");

      // Subscribe to the channel
      channel = await pusher.subscribe(
        channelName: 'admin_channel',
        onEvent: (event) {
          print("Event received: ${event.data}");
          if (event.eventName == 'admin_event') {
            // Match the backend event name
            print("Event data: ${event.data}");
            // Fetch updated chat messages when a new message is received
            getMyChat();
          }
        },
      );

      print("Subscribed to channel: admin_channel");
    } catch (e) {
      print("Pusher initialization error: $e");
    }
  }

  Future<void> sendMessageCubit(SendMessageModel message) async {
    try {
      await sendMessage(message);

      // Add the sent message to the state immediately
      if (state is GetMyChatSuccess) {
        final currentState = state as GetMyChatSuccess;
        final newMessage = Messages(
          message: message.message,
          createdAt: DateTime.now().toString(),
        );

        final updatedMessages = [
          ...?currentState.myChat.data?.messages,
          newMessage
        ];
        final updatedData =
            currentState.myChat.data?.copyWith(messages: updatedMessages);
        final updatedChat = currentState.myChat.copyWith(data: updatedData);

        emit(GetMyChatSuccess(myChat: updatedChat));
      }

      emit(SendMessageSuccess());
    } catch (e) {
      emit(SendMessageFaluire(errMessage: e.toString()));
    }
  }

  Future<void> getMyChat() async {
    try {
      final myChat = await fetchMyChat();
      print("Fetched chat messages: ${myChat.data!.messages}");
      cachedMessages = myChat; // Update cached messages
      emit(GetMyChatSuccess(myChat: myChat));
    } catch (e) {
      print("Failed to fetch chat messages: $e");
      emit(GetMyChatFaluire(errMessage: e.toString()));
    }
  }

  @override
  Future<void> close() {
    pusher.disconnect();
    return super.close();
  }
}
