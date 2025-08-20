# Adventure Sports Management System

A comprehensive Clarity smart contract system for managing adventure sports and extreme activities with focus on safety, compliance, and risk management.

## System Overview

This system provides a decentralized platform for adventure sports operators to manage:
- Safety equipment inspection and certification tracking
- Participant waivers and medical clearance documentation
- Transparent insurance coverage and liability management
- Real-time weather monitoring and activity condition assessment
- Guide certification and emergency response coordination

## Contract Architecture

### 1. Safety Equipment Contract (`safety-equipment.clar`)
- Tracks equipment inventory with unique identifiers
- Manages inspection schedules and certification status
- Records maintenance history and replacement cycles
- Validates equipment compliance before activity approval

### 2. Participant Management Contract (`participant-management.clar`)
- Stores participant profiles and medical clearance status
- Manages digital waiver signatures and consent tracking
- Tracks participant experience levels and activity history
- Handles emergency contact information securely

### 3. Insurance & Liability Contract (`insurance-liability.clar`)
- Manages insurance policy details and coverage limits
- Tracks liability waivers and legal compliance
- Records incident reports and claim processing
- Provides transparent coverage verification for participants

### 4. Weather Monitoring Contract (`weather-monitoring.clar`)
- Integrates weather data for activity condition assessment
- Manages activity approval based on weather thresholds
- Tracks historical weather patterns for risk analysis
- Provides automated activity cancellation triggers

### 5. Guide Certification Contract (`guide-certification.clar`)
- Manages guide credentials and certification tracking
- Records training completion and skill assessments
- Handles emergency response certification requirements
- Tracks guide availability and activity assignments

## Key Features

### Safety-First Design
- All activities require equipment inspection verification
- Participant medical clearance mandatory before participation
- Weather conditions automatically assessed for safety
- Guide certification validated for each activity type

### Transparency & Trust
- All safety records immutably stored on blockchain
- Insurance coverage details publicly verifiable
- Equipment maintenance history fully auditable
- Incident reporting with tamper-proof records

### Compliance Management
- Automated waiver and consent tracking
- Regulatory compliance monitoring
- Insurance requirement validation
- Emergency response protocol enforcement

## Data Structures

### Equipment Record
```clarity
{
  equipment-id: uint,
  equipment-type: (string-ascii 50),
  inspection-date: uint,
  expiry-date: uint,
  status: (string-ascii 20),
  inspector-id: principal
}
