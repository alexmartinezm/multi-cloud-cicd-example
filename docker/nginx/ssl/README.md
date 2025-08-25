# SSL Certificates Directory

This directory should contain SSL certificates for HTTPS configuration in development and testing environments.

## Development Setup

For local development, you can generate self-signed certificates:

```bash
# Generate private key
openssl genrsa -out key.pem 2048

# Generate certificate signing request
openssl req -new -key key.pem -out cert.csr

# Generate self-signed certificate
openssl x509 -req -days 365 -in cert.csr -signkey key.pem -out cert.pem

# Or generate both in one command
openssl req -x509 -newkey rsa:2048 -keyout key.pem -out cert.pem -days 365 -nodes \
  -subj "/C=US/ST=CA/L=San Francisco/O=MultiCloud/OU=Dev/CN=localhost"
```

## Production Setup

For production environments, use certificates from a trusted Certificate Authority (CA) such as:

- Let's Encrypt (free)
- DigiCert
- GlobalSign
- AWS Certificate Manager (for AWS deployments)
- Azure Key Vault Certificates (for Azure deployments)

## File Structure

- `cert.pem` - SSL certificate
- `key.pem` - Private key
- `chain.pem` - Certificate chain (if applicable)
- `fullchain.pem` - Full certificate chain including root CA

## Security Notes

- Never commit private keys to version control
- Use proper file permissions (600 for private keys, 644 for certificates)
- Regularly rotate certificates before expiration
- Use strong encryption algorithms (RSA 2048+ or ECDSA P-256+)
- Implement proper certificate validation in applications
