# PlaylistVote

**PlaylistVote** is a decentralized voting system smart contract for collaborative music playlist creation on the Stacks blockchain. It enables users to create playlists, propose songs, vote on proposals, and manage collaborative music playlists through a democratic process.

## 🎵 Features

- **Playlist Creation**: Users can create named playlists with descriptions and configurable voting thresholds
- **Permission Management**: Granular permission system for proposal submission, voting, and administration
- **Song Proposals**: Submit songs with title and artist information for playlist inclusion
- **Democratic Voting**: Vote for or against song proposals with transparent vote counting
- **Time-based Proposals**: Proposals have expiration times to ensure timely decision-making
- **Proposal Execution**: Successful proposals automatically add songs to playlists
- **Comprehensive Query System**: Read-only functions to inspect playlists, songs, proposals, and votes

## 🔧 Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v2
- **Epoch**: 2.5
- **Contract Version**: 1.0.0
- **Test Framework**: Vitest with Clarinet SDK

## 📦 Installation

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet/) - Stacks smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [TypeScript](https://www.typescriptlang.org/)

### Setup

1. **Clone the repository:**
   ```bash
   git clone <repository-url>
   cd PlaylistVote
   ```

2. **Navigate to contract directory:**
   ```bash
   cd PlaylistVote_contract
   ```

3. **Install dependencies:**
   ```bash
   npm install
   ```

4. **Verify installation:**
   ```bash
   clarinet check
   ```

## 🚀 Usage Examples

### Creating a Playlist

```clarity
;; Create a playlist with minimum 3 votes required
(contract-call? .PlaylistVote create-playlist 
  "My Awesome Playlist" 
  "A collaborative playlist for our community" 
  u3)
```

### Granting Permissions

```clarity
;; Grant proposal and voting permissions to a user
(contract-call? .PlaylistVote grant-permissions 
  u1              ;; playlist-id
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; user principal
  true            ;; can-propose
  true            ;; can-vote
  false)          ;; make-admin
```

### Proposing a Song

```clarity
;; Propose a song for playlist inclusion (expires in 144 blocks ~24 hours)
(contract-call? .PlaylistVote propose-song 
  u1              ;; playlist-id
  "Bohemian Rhapsody" 
  "Queen" 
  u144)           ;; duration-blocks
```

### Voting on Proposals

```clarity
;; Vote in favor of a proposal
(contract-call? .PlaylistVote vote-on-proposal u1 true)

;; Vote against a proposal  
(contract-call? .PlaylistVote vote-on-proposal u1 false)
```

### Executing Successful Proposals

```clarity
;; Execute a proposal that has enough votes
(contract-call? .PlaylistVote execute-proposal u1)
```

## 📚 Contract Functions Documentation

### Public Functions

#### `create-playlist`
Creates a new playlist with specified parameters.

**Parameters:**
- `name` (string-ascii 100): Playlist name
- `description` (string-ascii 500): Playlist description  
- `min-votes` (uint): Minimum votes required for proposal execution

**Returns:** `(response uint uint)` - Playlist ID on success

#### `grant-permissions`
Grants permissions to a user for a specific playlist. Only playlist creators or admins can grant permissions.

**Parameters:**
- `playlist-id` (uint): Target playlist ID
- `user` (principal): User to grant permissions to
- `can-propose` (bool): Permission to propose songs
- `can-vote` (bool): Permission to vote on proposals
- `make-admin` (bool): Grant administrative privileges

**Returns:** `(response bool uint)`

#### `propose-song`
Proposes a song to be added to a playlist. Requires proposal permissions.

**Parameters:**
- `playlist-id` (uint): Target playlist ID
- `title` (string-ascii 100): Song title
- `artist` (string-ascii 100): Artist name
- `duration-blocks` (uint): Proposal expiration time in blocks (default: 144 blocks ~24 hours)

**Returns:** `(response uint uint)` - Proposal ID on success

#### `vote-on-proposal`
Casts a vote on an active proposal. Each user can only vote once per proposal.

**Parameters:**
- `proposal-id` (uint): Target proposal ID
- `vote` (bool): Vote choice (true = for, false = against)

**Returns:** `(response bool uint)`

#### `execute-proposal`
Executes a successful proposal, adding the song to the playlist. Can be called by proposal creator or playlist admins.

**Parameters:**
- `proposal-id` (uint): Proposal ID to execute

**Returns:** `(response uint uint)` - Song ID on success

### Read-Only Functions

#### `get-playlist`
Retrieves playlist information by ID.

#### `get-playlist-song`
Retrieves song information from a specific playlist.

#### `get-proposal`
Retrieves proposal information by ID.

#### `get-user-vote`
Retrieves a user's vote on a specific proposal.

#### `get-user-permissions`
Retrieves user permissions for a specific playlist.

#### `can-execute-proposal`
Checks if a proposal meets execution criteria.

#### Counter Functions
- `get-playlist-counter`: Returns total number of playlists
- `get-proposal-counter`: Returns total number of proposals  
- `get-playlist-song-count`: Returns number of songs in a playlist

## 🧪 Testing

### Run Tests

```bash
npm test
```

### Run Tests with Coverage

```bash
npm run test:report
```

### Watch Mode

```bash
npm run test:watch
```

## 🚀 Deployment Guide

### Local Development (Devnet)

1. **Start Clarinet console:**
   ```bash
   clarinet console
   ```

2. **Deploy contract:**
   ```clarity
   ::deploy_contract PlaylistVote
   ```

### Testnet Deployment

1. **Configure testnet settings in `settings/Testnet.toml`**

2. **Deploy to testnet:**
   ```bash
   clarinet deployments apply --devnet
   ```

### Mainnet Deployment

1. **Update `settings/Mainnet.toml` with production configuration**

2. **Deploy to mainnet:**
   ```bash
   clarinet deployments apply --mainnet
   ```

## 🔒 Security Considerations

### Access Control
- **Admin Privileges**: Only playlist creators and designated admins can grant permissions
- **Proposal Permissions**: Users must have explicit permission to propose songs
- **Voting Permissions**: Users must have explicit permission to vote on proposals
- **Single Vote Policy**: Each user can only vote once per proposal

### Validation
- **Input Validation**: All string inputs are validated for non-empty content
- **Proposal Expiration**: Proposals have time limits to prevent indefinite voting periods  
- **Vote Requirements**: Proposals require minimum votes and majority approval
- **Execution Guards**: Proposals can only be executed once and must meet all criteria

### Error Handling
The contract implements comprehensive error handling with descriptive error codes:

- `u100`: Owner-only operation
- `u101`: Resource not found
- `u102`: Resource already exists
- `u103`: Unauthorized access
- `u104`: Invalid input parameters
- `u105`: User already voted
- `u106`: Proposal expired
- `u107`: Insufficient votes for execution

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## 📄 License

This project is licensed under the ISC License.

## 🔗 Links

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Clarinet Documentation](https://docs.hiro.so/clarinet/)
- [Stacks Explorer](https://explorer.stacks.co/)

---

**Built with ❤️ on Stacks**