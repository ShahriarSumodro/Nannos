/// Where the app talks to. Same backend as the website.
class Env {
  static const apiBase = String.fromEnvironment(
    'NANNOS_API',
    defaultValue: 'https://nannos-web.noteeveryday.workers.dev',
  );
  static const appVersion = '0.1.0';
}
