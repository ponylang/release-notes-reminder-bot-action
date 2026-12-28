## Accept both documented credential formats

The reminder action now accepts both a bare token and the documented `actor:token` value in `API_CREDENTIALS`. A workflow that passes `actor:token` can post a reminder with the supplied token.

## Download the Linux binary

Versioned GitHub Releases include a static x86-64 Linux build and its SHA-512 checksum. The Linux binary uses the system certificate store and accepts the same inputs as the Docker action.

