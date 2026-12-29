import { apiFetch } from './api/api-client';

export interface AppVersionConfig {
  enabled: boolean;
  latestVersion: string;
  latestBuildNumber: number;
  minVersion: string;
  minBuildNumber: number;
  forceUpdate: boolean;
  title: string;
  message: string;
  androidStoreUrl: string;
  iosStoreUrl: string;
  updatedAt: string | null;
  updatedBy: string | null;
  firestoreDocumentPath: string;
}

export interface UpdateAppVersionConfigDto {
  enabled: boolean;
  latestVersion: string;
  latestBuildNumber: number;
  minVersion: string;
  minBuildNumber: number;
  forceUpdate: boolean;
  title: string;
  message: string;
  androidStoreUrl: string;
  iosStoreUrl: string;
}

export const appVersionService = {
  getConfig: () => apiFetch<AppVersionConfig>('/admin/app-version'),
  updateConfig: (dto: UpdateAppVersionConfigDto) =>
    apiFetch<AppVersionConfig>('/admin/app-version', {
      method: 'PUT',
      body: dto,
    }),
};
