import React from 'react';
import { render, screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';
import { ContestantTelemetryCard } from '../../src/features/contestants/ContestantTelemetryCard';

describe('ContestantTelemetryCard', () => {
  it('displays last online, IP/location, applied-from, submitted-from, and devices', () => {
    const recentIso = new Date(Date.now() - 60_000).toISOString();
    render(
      <ContestantTelemetryCard
        ownerTelemetry={{
          lastSeenAt: recentIso,
          lastIpAddress: '49.37.148.10',
          lastLocation: 'Bengaluru, KA, IN',
          lastPlatform: 'ANDROID',
          lastDeviceSummary: 'Samsung SM-S928B · Android 15 · v1.0.1+5',
          devices: [
            {
              id: 'dev-row-1',
              deviceInstallId: 'dev_1',
              platform: 'ANDROID',
              deviceBrand: 'Samsung',
              deviceModel: 'SM-S928B',
              osVersion: 'Android 15',
              appVersion: '1.0.1+5',
              deviceSummary: 'Samsung SM-S928B · Android 15 · v1.0.1+5',
              lastIpAddress: '49.37.148.10',
              lastLocation: 'Bengaluru, KA, IN',
              firstSeenAt: '2026-12-20T10:00:00.000Z',
              lastSeenAt: recentIso,
            },
          ],
        }}
        applicationOrigin={{
          appliedIpAddress: '49.37.140.5',
          appliedLocation: 'Mysuru, KA, IN',
          appliedDeviceSummary: 'iPhone16,2 · iOS 18.2 · v1.0.1+5',
          submittedIpAddress: '49.37.148.10',
          submittedLocation: 'Bengaluru, KA, IN',
          submittedDeviceSummary: 'Samsung SM-S928B · Android 15 · v1.0.1+5',
        }}
      />,
    );

    expect(screen.getByText('Device, IP & Activity Telemetry')).toBeInTheDocument();
    expect(screen.getByText('Active now')).toBeInTheDocument();
    expect(screen.getAllByText('Bengaluru, KA, IN').length).toBeGreaterThanOrEqual(2);
    expect(screen.getAllByText('49.37.148.10').length).toBeGreaterThanOrEqual(2);
    expect(screen.getByText('Mysuru, KA, IN')).toBeInTheDocument();
    expect(screen.getByText('49.37.140.5')).toBeInTheDocument();
    expect(screen.getByText('Tracked Devices (1)')).toBeInTheDocument();
    expect(
      screen.getAllByText('Samsung SM-S928B · Android 15 · v1.0.1+5').length,
    ).toBeGreaterThanOrEqual(1);
  });

  it('renders clean empty state when no telemetry exists yet', () => {
    render(<ContestantTelemetryCard ownerTelemetry={null} applicationOrigin={null} />);

    expect(screen.getByText('No activity recorded yet')).toBeInTheDocument();
    expect(screen.getByText('Tracked Devices (0)')).toBeInTheDocument();
  });
});
