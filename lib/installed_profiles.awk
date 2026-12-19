# Reads `system_profiler -xml SPConfigurationProfileDataType` and prints one
# line per installed configuration profile: "<PayloadIdentifier> <PayloadUUID>".
/<key>spconfigprofile_profile_identifier<\/key>/ {
  getline
  gsub(/.*<string>|<\/string>.*/, "")
  id = $0
}
/<key>spconfigprofile_profile_uuid<\/key>/ {
  getline
  gsub(/.*<string>|<\/string>.*/, "")
  if (id != "" && $0 ~ /^[0-9A-Fa-f-]+$/) print id, $0
  id = ""
}
