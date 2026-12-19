const List<String> cliSupportedPublishTargets = <String>['local', 'static'];

const String miniProgramToolingVersion = '0.7.23';

const androidCapabilityUsage =
    '<location|file|camera|gallery|microphone|flashlight|display-brightness|qr|share|clipboard|vibration|phone|maps|bluetooth|nfc|audio|video>';

const List<String> cliCapabilityIds = <String>[
  'publish.static',
  'artifact.build',
  'artifact.verify',
  'publisher_api.mock.scaffold',
  'publisher_api.mock.run',
  'publisher_backend.contract.init',
  'publisher_backend.contract.validate',
  'publisher_backend.contract.smoke',
  'publisher_api.contract.init',
  'publisher_api.contract.validate',
  'publisher_api.contract.smoke',
];
