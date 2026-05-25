# Installing MongoDB

## MongoDB Editions

MongoDB comes in two main editions:

**MongoDB Community Edition** — The free, open-source version. This is what we'll use for learning and development. It includes the core database server, the shell, and all the fundamental features.

**MongoDB Atlas** — MongoDB's fully managed cloud database service. Atlas handles provisioning, configuration, backups, and scaling for you. It offers a free tier that's useful for learning and small projects without installing anything locally.

---

## Installing MongoDB Community Edition

### Windows

1. Download the MongoDB Community Server installer from the [MongoDB Download Center](https://www.mongodb.com/try/download/community). Select the current version, Windows, and the MSI package.
2. Run the installer. Choose "Complete" for the setup type.
3. Keep the **"Install MongoDB as a Service"** option checked — this runs MongoDB automatically in the background.
4. The installer includes **MongoDB Compass**, a GUI for browsing and querying your databases. Leave that option checked.
5. Complete the installation. The MongoDB service starts automatically.

After installation, the `mongosh` shell (MongoDB Shell) should be available from your terminal. Test it:

```bash
mongosh
```

If `mongosh` isn't recognized, you may need to add MongoDB's `bin` directory to your system PATH. The default installation path is typically `C:\Program Files\MongoDB\Server\<version>\bin`.

### macOS

The recommended approach is Homebrew:

```bash
brew tap mongodb/brew
brew install mongodb-community
```

Start the MongoDB service:

```bash
brew services start mongodb-community
```

Then connect with the shell:

```bash
mongosh
```

### Linux (Ubuntu/Debian)

MongoDB provides official packages. Follow the instructions for your specific distribution version on the MongoDB documentation site, as the repository setup varies. The general process:

1. Import the MongoDB public GPG key
2. Add the MongoDB repository to your package sources
3. Install the `mongodb-org` package
4. Start the `mongod` service

```bash
sudo systemctl start mongod
sudo systemctl enable mongod
```

---

## MongoDB Compass

**MongoDB Compass** is the official GUI for MongoDB. It lets you visually explore databases, collections, and documents without writing queries in the shell. It's useful for:

- Browsing documents and collections
- Running queries with a visual query builder
- Viewing query performance and indexes
- Importing and exporting data

Compass is installed alongside MongoDB on Windows. On macOS and Linux, it can be downloaded separately from the MongoDB website.

---

## Verifying the Installation

Once MongoDB is running, open `mongosh` and confirm you can connect:

```bash
mongosh
```

You should see a connection message and a prompt. Try a quick command:

```javascript
db.version()
```

This returns the MongoDB server version, confirming everything is working. Type `exit` to leave the shell.

---

## MongoDB Atlas (Cloud Alternative)

If local installation isn't practical, MongoDB Atlas provides a free-tier cluster:

1. Create an account at [mongodb.com/atlas](https://www.mongodb.com/atlas)
2. Create a free shared cluster (M0 tier)
3. Set up a database user and whitelist your IP address
4. Connect using the provided connection string — either through `mongosh`, Compass, or an application driver like PyMongo

Atlas is particularly useful when working across machines or when you want to skip the local setup entirely.
