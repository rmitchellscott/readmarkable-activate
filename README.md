# READMarkable Activation Code Generator

Generate valid activation codes for the READMarkable KOReader Installer.

## Background

The READMarkable installer uses HMAC-SHA256 signed activation codes. The secret keys are hardcoded in the distributed binaries and can be extracted by anyone who downloads the installer. This tool simply automates what the official website does.

## Usage

```bash
./generate-activation.sh <machine_id> [duration_days] [version]
```

### Examples

```bash
# Generate 90-day activation (default)
./generate-activation.sh abc123def456

# Generate 1-year activation
./generate-activation.sh abc123def456 365

# Generate for specific version
./generate-activation.sh abc123def456 90 v26.01.18
```

### Arguments

| Argument | Description | Default |
|----------|-------------|---------|
| `machine_id` | Machine ID from the installer's activation screen | (required) |
| `duration_days` | License duration in days | 90 |
| `version` | Installer version | latest in keys.json |

## Requirements

- `jq` - JSON processor (`brew install jq`)
- `openssl` - For HMAC-SHA256 (pre-installed on macOS/Linux)

## Adding New Versions

When a new version of the installer is released, extract the secret key from the binary and add it to `keys.json`:

```json
{
  "versions": {
    "v26.01.18": {
      "key": "remarkable_koreader_installer_activation_secret_key_ga_v26.01.18",
      "default_duration_days": 90
    }
  },
  "default_version": "v26.01.18"
}
```

## How It Works

The activation code format is:
```
base64(machine_id:timestamp:duration_days:base64(hmac_sha256(message, secret_key)))
```

Where `message` = `machine_id:timestamp:duration_days`

## License

MIT
