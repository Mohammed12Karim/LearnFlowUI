import 'dart:convert';
// import 'dart:ffi';
import 'dart:io';

import 'package:learnflow/main.dart';
import 'package:learnflow/resources.dart';
import 'package:http/http.dart' as http;

class UserFetcher {
  Future<ShorterUserInfo?> fetchShortUserInfo(
    int id, {
    bool isAdmin = false,
  }) async {
    Uri url;
    if (isAdmin == true) {
      url = Uri.parse("$server_url/admin/$id");
    } else {
      url = Uri.parse("$server_url/user/$id");
    }

    var response = await http.get(url);

    int userId;
    String username;
    List<String> emails;
    List<Session> sessions;
    switch (response.statusCode) {
      case 200:
        var data = jsonDecode(response.body);
        userId = data['id'];
        username = data['name'];
        if (isAdmin == true) {
          emails = data['emails'];
          sessions = data['sessions'];
          return FullUserInfo(userId, username, emails, sessions);
        }
        return ShorterUserInfo(userId, username);
      default:
        return null;
    }
  }

  Future<String?> deleteUser(int id, {bool isAdmin = false}) async {
    Uri url;
    if (isAdmin == true) {
      url = Uri.parse("$server_url/admin/$id");
    } else {
      url = Uri.parse("$server_url/user/$id");
    }

    var response = await http.delete(
      url,
      headers: {
        'Content-Type': "application/json",
        'Accept': "application/json",
      },
    );
    switch (response.statusCode) {
      case 200:
        return response.body;
      default:
        return null;
    }
  }
}

class SessionFetcher {
  Future<List<Session>> fetchAllSessions() async {
    try {
      final response = await http.get(
        Uri.parse("$server_url/session/user"),
        headers: {'Content-Type': "application/json"},
      );

      if (response.statusCode == HttpStatus.ok) {
        final List<dynamic> data = jsonDecode(response.body);
        return data
            .map(
              (item) => Session(
                item['id'],
                item['formationId'],
                DateTime.parse(item['start']),
                DateTime.parse(item['end']),
                ShorterUserInfo(
                  item['responsible']['id'],
                  item['responsible']['name'],
                ),
              ),
            )
            .toList();
      } else {
        throw Exception('Failed to load sessions: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Session fetch error: $e');
    }
  }

  Future<Session?> fetchSession(int id, {bool isAdmin = false}) async {
    final path = isAdmin
        ? "$server_url/session/admin/$id"
        : "$server_url/session/user/$id";
    Uri url = Uri.parse(path);

    var response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    );

    int sessionId;
    int formation;
    DateTime start;
    DateTime end;
    ShorterUserInfo responsible;
    switch (response.statusCode) {
      case 200:
        var data = jsonDecode(response.body);
        sessionId = data['id'];
        formation = data['formationId'];
        start = DateTime.parse(data['start']);
        end = DateTime.parse(data['end']);
        responsible = data['responsible'];
        if (isAdmin == true) {}
        return Session(sessionId, formation, start, end, responsible);
      default:
        return null;
    }
  }

  Future<String?> deleteSession(int sessionId, String token) async {
    var url = Uri.parse("$server_url/session/admin/$sessionId");

    var response = await http.delete(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    );

    switch (response.statusCode) {
      case HttpStatus.ok:
        return response.body;
      case HttpStatus.notFound:
        var data = jsonDecode(response.body);
        return data['message'];
      default:
    }

    return null;
  }

  Future<FullSessionInfo> registerSession(
    int formationId,
    DateTime start,
    DateTime end,
    int responsibleId,
  ) async {
    var url = Uri.parse("$server_url/session/admin");
    var response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'formationId': formationId,
        'start': start,
        'end': end,
        'responsibleId': responsibleId,
      }),
    );
    switch (response.statusCode) {
      case HttpStatus.created:
        var data = jsonDecode(response.body);
        return FullSessionInfo(
          data['id'],
          data['formationId'],
          data['start'],
          data['end'],
          data['responsibleId'],
          data['participants'],
        );
      case HttpStatus.notFound:
        throw Exception(response.body);
      default:
        throw Error();
    }
  }
}

class FormationFetcher {
  Future<List<Formation>> fetchAll({bool isAdmin = false}) async {
    Uri url = isAdmin
        ? Uri.parse("$server_url/formation/admin")
        : Uri.parse("$server_url/formation/user");

    var response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    );
    if (response.statusCode == HttpStatus.ok) {
      return jsonDecode(response.body);
    }
    throw Exception("Untuthorized");
  }

  Future<Formation> fetchFormation(int id, {bool isAdmin = false}) async {
    var url = isAdmin
        ? Uri.parse("$server_url/formation/admin/$id")
        : Uri.parse("$server_url/formation/user/$id");

    var response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    );
    if (response.statusCode == HttpStatus.ok) {
      var data = jsonDecode(response.body);
      return Formation(
        data['id'],
        data['title'],
        data['content'],
        data['duration'],
      );
    }
    throw Exception("Untuthorized");
  }
}
