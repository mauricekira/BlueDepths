# BlueDepths Protocol 

## Overview
BlueDepths is a decentralized protocol built on the Stacks blockchain for managing underwater research station operations. It provides automated emergency protocols, resource allocation, and safety monitoring for deep-sea missions.

## Features
- **Mission Management**: Launch and coordinate underwater research missions
- **Resource Allocation**: Distribute oxygen supplies, diving equipment, and emergency kits
- **Emergency Protocols**: Automated safety procedures with supervisor oversight
- **Surface Communications**: Regular check-ins with surface stations
- **Real-time Monitoring**: Track dive durations and researcher assignments

## Smart Contract Functions

### Public Functions

#### `launch-mission`
Initiates a new underwater research mission
- **Parameters**: `dive-supervisor` (principal)
- **Returns**: Success confirmation or error

#### `assign-researcher`
Assigns a researcher to the mission with resource allocation
- **Parameters**: 
  - `researcher` (principal)
  - `allocation` (uint) - Resource allocation amount
  - `resource` (string-ascii 13) - Type of resource
  - `log` (optional string-utf8 256) - Dive log entry

#### `submit-surface-report`
Submit regular surface contact reports
- **Parameters**: `optional-rotation` (optional uint) - Dive rotation duration

#### `execute-emergency-protocol`
Emergency evacuation protocol (supervisor only)
- **Parameters**: `mission-leader` (principal)

### Read-Only Functions

- `get-mission`: Retrieve mission details
- `get-researcher`: Get researcher assignment info
- `is-mission-diving`: Check if mission is active
- `get-valid-resource-types`: List supported resource types

## Resource Types
- `OXYGEN-SUPPLY`: Life support systems
- `DIVING-EQUIPMENT`: Specialized diving gear
- `EMERGENCY-KITS`: Emergency response equipment
- `SONAR-DEVICES`: Navigation and mapping tools
- `HABITAT-PODS`: Underwater shelter systems
- `PRESSURE-DATA`: Environmental monitoring

## Safety Features
- Minimum/Maximum dive duration limits (30-365 days)
- Resource allocation validation
- Emergency protocol activation based on communication timeouts
- Supervisor authorization for critical operations

## Usage Example
```clarity
;; Launch a new mission
(launch-mission 'SP1SUPERVISOR123...)

;; Assign researcher with oxygen allocation
(assign-researcher 'SP1RESEARCHER456... u25 "OXYGEN-SUPPLY" (some u"Initial dive log entry"))

;; Submit regular surface report
(submit-surface-report (some u5184000)) ;; 60 days rotation
```

## Error Codes
- `ERR-ACCESS-DENIED` (100): Insufficient permissions
- `ERR-MISSION-ALREADY-ACTIVE` (101): Mission already running
- `ERR-EMERGENCY-INITIATED` (104): Emergency protocol active
- `ERR-INSUFFICIENT-RESOURCES` (105): Not enough resources allocated

## Security Considerations
- Only mission leaders can assign researchers
- Supervisors have emergency protocol authority
- Resource allocations are validated and capped
- All operations are recorded on-chain for transparency

## Deployment
Deploy on Stacks blockchain testnet/mainnet using Clarinet or similar tools.
