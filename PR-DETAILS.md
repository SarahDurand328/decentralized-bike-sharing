## Summary

This PR introduces the bike fleet management system for the decentralized bike sharing platform. The contract enables communities to manage bicycle fleets, coordinate maintenance, control user access, and promote cycling advocacy through blockchain technology.

## Changes

### Smart Contract: bike-fleet-manager

A comprehensive 362-line Clarity smart contract that provides complete bike-sharing operations:

**Core Features:**
- **Bike Fleet Management**: Register bikes with detailed tracking (model, status, location, usage statistics)
- **User Registration**: Onboard community members with reputation scoring system
- **Session Management**: Start and end ride sessions with automatic status updates
- **Maintenance Coordination**: Report issues, prioritize repairs, track completion
- **Cycling Advocacy**: Community infrastructure reporting system

**Key Functions:**
- `register-bike`: Add new bicycles to the fleet (owner only)
- `register-user`: Self-service user registration
- `start-ride`: Begin riding session with availability checks
- `end-ride`: Complete ride with statistics updates
- `report-maintenance`: Flag bikes needing repair
- `complete-maintenance`: Mark repairs as finished (owner only)
- `update-bike-status`: Administrative status management
- `report-infrastructure`: Submit cycling infrastructure feedback

**Data Structures:**
- Bike registry with 8 tracked attributes
- User profiles with reputation scores
- Active session tracking
- Maintenance record history
- Infrastructure feedback system

**Status Management:**
- Available (u1)
- In-use (u2)
- Maintenance (u3)
- Retired (u4)

## Technical Details

- **Language**: Clarity
- **Lines of Code**: 362
- **Functions**: 17 (8 public, 7 read-only)
- **Data Maps**: 5
- **Error Handling**: 8 distinct error codes
- **Validation**: All user inputs validated with proper assertions

## Testing

Contract passes `clarinet check` with valid syntax. Ready for integration testing.

## Impact

This contract provides the foundation for sustainable community transportation by:
- Ensuring transparent bike fleet operations
- Automating maintenance tracking
- Building user accountability through reputation
- Supporting cycling infrastructure improvements
- Reducing carbon emissions through bike usage promotion
