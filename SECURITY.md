# Security

Please report a problem in private: **Security → Report a vulnerability** on this repository's page.

What matters most here: `taarof` runs commands, writes to a folder in `/tmp`, and puts a file into every Node and Bun
process of a run. So these are always worth a report:

- another user of the Mac, or a repository you only cloned, that changes what runs, what is loaded or what is deleted
- a file or folder outside the ones in [docs/how-it-works.md](docs/how-it-works.md) that is written or deleted
- a command line or output that others can read

Only the newest version gets fixes.
