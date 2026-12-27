addToLibrary({
  report_error__deps: ['$UTF8ToString'],
  report_error: (message) => Module['onParseError'](UTF8ToString(message)),
});
