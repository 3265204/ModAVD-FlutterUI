typedef Json = Map<String, dynamic>;
Json obj(Object? value) => value is Json ? value : {};
List<Json> rows(Object? value) =>
    value is List ? value.whereType<Json>().toList() : [];
String val(dynamic value, [String fallback = '']) =>
    value == null || value == '' ? fallback : value.toString();

String safe(Object? text) => '$text'
    .replaceAll(RegExp(r'[\da-fA-F]{64}\b'), '[***]')
    .replaceAll(RegExp(r'(https?://|socks5://)[^ /@]+@'), '***@')
    .replaceAll(
      RegExp(
        r'(?:[?&](?:t|token|key|cdk)=|Bearer\s+)[^\s&]+',
        caseSensitive: false,
      ),
      '[***]',
    );
