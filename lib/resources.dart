// import 'package:flutter/material.dart';

class ShorterUserInfo {
  final int id;
  String name;
  ShorterUserInfo(this.id, this.name);
}

class FullUserInfo extends ShorterUserInfo {
  List<String> emails;
  List<Session> sessions;
  FullUserInfo(int id, String name, this.emails, this.sessions)
    : super(id, name);
}

class Formation {
  final int id;
  String title;
  String content;
  Duration duration;

  Formation(this.id, this.title, this.content, this.duration);
}

class FullFormationInfo extends Formation {
  List<Session> on_going_sessions;
  FullFormationInfo(
    int id,
    String title,
    String content,
    Duration duration,
    this.on_going_sessions,
  ) : super(id, title, content, duration);
}

class Session {
  final int id;
  int formation;
  DateTime start;
  DateTime end;
  ShorterUserInfo responsible;
  Session(this.id, this.formation, this.start, this.end, this.responsible);
}

class FullSessionInfo extends Session {
  List<ShorterUserInfo> participants;

  FullSessionInfo(
    int id,
    int formation,
    DateTime start,
    DateTime end,
    ShorterUserInfo responsible,
    this.participants,
  ) : super(id, formation, start, end, responsible);
}
