
class SdkInfo {
  static SdkInformationModel getPackageInformation() {
    // Keep in step with `version:` in pubspec.yaml (checked by a test).
    const sdkInformation = SdkInformationModel("flutter_core_sdk", "2.0.2");
    return sdkInformation;
  }
}

class SdkInformationModel {
  final String sdkName;
  final String sdkVersion;

  const SdkInformationModel(this.sdkName, this.sdkVersion);
}
