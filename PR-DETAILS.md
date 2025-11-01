## Overview

This PR introduces two smart contracts for tracking and analyzing video meeting fatigue and communication anxiety on the Stacks blockchain.

## Changes

### New Contracts

#### 1. zoom-fatigue-intensity-meter.clar (270 lines)

A comprehensive fatigue tracking system that measures the suffering levels of back-to-back video calls.

**Features:**
- Records meeting duration, timestamps, and participant data
- Calculates fatigue scores based on:
  - Meeting duration (0-40 points)
  - Back-to-back meeting penalty (0-25 points)
  - Daily meeting count penalty (0-20 points)
  - Consecutive meeting penalty (0-15 points)
- Tracks participant statistics including total meetings, minutes, and fatigue trends
- Daily fatigue tracking with peak score detection
- Automatic back-to-back meeting detection (within 15 minutes)

**Data Structures:**
- `meetings` - Individual meeting records with fatigue scores
- `participant-stats` - Cumulative participant statistics
- `daily-fatigue` - Day-by-day fatigue tracking
- `fatigue-levels` - Fatigue classification system

**Public Functions:**
- `record-meeting` - Records a new meeting and calculates fatigue
- `reset-daily-fatigue` - Resets daily tracking
- `update-global-average` - Updates system-wide metrics

#### 2. camera-on-anxiety-predictor.clar (480 lines)

An anxiety detection system that alerts when users forget to unmute and tracks communication mishaps.

**Features:**
- Real-time mute/unmute state tracking
- Alert system for prolonged mute (5+ minutes)
- Anxiety score calculation based on:
  - Frequent mute/unmute toggling (0-30 points)
  - Extended mute duration (0-25 points)
  - Camera off time (0-20 points)
  - Incident penalties (0-25 points)
- Session-based tracking with incident recording
- Alert management system

**Data Structures:**
- `meeting-sessions` - Session tracking with anxiety metrics
- `anxiety-incidents` - Individual incident records
- `user-anxiety-stats` - User-level statistics
- `mute-state` - Real-time mute state tracking
- `active-alerts` - Alert management

**Public Functions:**
- `start-session` - Initializes a new meeting session
- `toggle-mute` - Records mute/unmute actions
- `record-incident` - Logs anxiety-inducing moments
- `end-session` - Finalizes session and calculates anxiety score
- `create-alert` - Creates alerts for prolonged mute
- `resolve-alert` - Resolves active alerts

### Technical Details

**Language:** Clarity (Stacks blockchain smart contract language)

**Design Principles:**
- No cross-contract calls
- No trait usage
- Self-contained logic
- Clean data structures
- Comprehensive validation

**Contract Validation:**
- ✅ All contracts pass `clarinet check`
- ✅ Syntactically valid Clarity code
- ✅ Proper error handling with custom error codes
- ✅ Read-only functions for data queries

## Testing

Both contracts include generated test files:
- `tests/zoom-fatigue-intensity-meter.test.ts`
- `tests/camera-on-anxiety-predictor.test.ts`

## Impact

These contracts enable:
- Transparent meeting time tracking
- Data-driven insights into meeting effectiveness
- Employee wellbeing monitoring
- Meeting culture improvement
- Blockchain-based accountability

## Configuration

Updated `Clarinet.toml` with both contract definitions:
```toml
[contracts.zoom-fatigue-intensity-meter]
path = "contracts/zoom-fatigue-intensity-meter.clar"

[contracts.camera-on-anxiety-predictor]
path = "contracts/camera-on-anxiety-predictor.clar"
```

## Next Steps

- [ ] Implement comprehensive unit tests
- [ ] Deploy to testnet
- [ ] Create frontend dashboard
- [ ] Add calendar integration
- [ ] Implement real-time alerting
