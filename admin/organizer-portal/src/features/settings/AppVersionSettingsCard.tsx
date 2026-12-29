'use client';

import React, { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { RefreshCw, Save, Smartphone, Sparkles } from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useToast } from '../../providers/toast-provider';
import {
  appVersionService,
  type UpdateAppVersionConfigDto,
} from '../../services/app-version.service';
import { getErrorMessage } from '../../services/api/error-handler';
import { PanelCard } from '../../components/cards/Cards';
import { AlertBanner } from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import {
  FormActions,
  FormField,
  PrimaryButton,
  SecondaryButton,
  TextAreaField,
  TextInput,
} from '../../components/forms/FormFields';

const DEFAULT_FORM: UpdateAppVersionConfigDto = {
  enabled: true,
  latestVersion: '1.0.1',
  latestBuildNumber: 5,
  minVersion: '1.0.0',
  minBuildNumber: 1,
  forceUpdate: false,
  title: 'Update Available',
  message: 'A newer version of Miss Karnataka is available with improvements and fixes.',
  androidStoreUrl:
    'https://play.google.com/store/apps/details?id=com.htcl.feminamissindiakarnataka',
  iosStoreUrl: '',
};

const QUERY_KEY = ['admin', 'app-version'] as const;

export function AppVersionSettingsCard() {
  const { grantedCapabilities } = useAuth();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const canManage =
    !grantedCapabilities || grantedCapabilities.has('EVENT_CONFIGURE');

  const query = useQuery({
    queryKey: QUERY_KEY,
    queryFn: () => appVersionService.getConfig(),
    retry: false,
  });

  const [form, setForm] = useState<UpdateAppVersionConfigDto>(DEFAULT_FORM);

  useEffect(() => {
    if (!query.data) return;
    setForm({
      enabled: query.data.enabled,
      latestVersion: query.data.latestVersion,
      latestBuildNumber: query.data.latestBuildNumber,
      minVersion: query.data.minVersion,
      minBuildNumber: query.data.minBuildNumber,
      forceUpdate: query.data.forceUpdate,
      title: query.data.title,
      message: query.data.message,
      androidStoreUrl: query.data.androidStoreUrl,
      iosStoreUrl: query.data.iosStoreUrl,
    });
  }, [query.data]);

  const saveMutation = useMutation({
    mutationFn: () => appVersionService.updateConfig(form),
    onSuccess: (updated) => {
      queryClient.setQueryData(QUERY_KEY, updated);
      notify({
        title: 'Mobile app version saved',
        description: `Synced to Firestore (${updated.firestoreDocumentPath}).`,
        tone: 'success',
      });
    },
    onError: (err) => {
      notify({
        title: 'Could not save app version config',
        description: getErrorMessage(err),
        tone: 'error',
      });
    },
  });

  const isDirty = Boolean(
    query.data &&
      (form.enabled !== query.data.enabled ||
        form.latestVersion !== query.data.latestVersion ||
        form.latestBuildNumber !== query.data.latestBuildNumber ||
        form.minVersion !== query.data.minVersion ||
        form.minBuildNumber !== query.data.minBuildNumber ||
        form.forceUpdate !== query.data.forceUpdate ||
        form.title !== query.data.title ||
        form.message !== query.data.message ||
        form.androidStoreUrl !== query.data.androidStoreUrl ||
        form.iosStoreUrl !== query.data.iosStoreUrl),
  );

  const updateField = <K extends keyof UpdateAppVersionConfigDto>(
    key: K,
    value: UpdateAppVersionConfigDto[K],
  ) => {
    setForm((prev) => ({ ...prev, [key]: value }));
  };

  return (
    <div className="lg:col-span-2">
      <PanelCard
        title="Mobile App Version Control"
        subtitle="Manage the Firestore document (app_config/version) that drives optional and force update prompts in the contestant mobile app."
      >
        <div className="space-y-5">
          {query.isError && (
            <AlertBanner tone="warning" title="Firestore config unavailable">
              {getErrorMessage(query.error)}
            </AlertBanner>
          )}

          {!canManage && (
            <AlertBanner tone="info" title="Read-only view">
              Platform-level <code>EVENT_CONFIGURE</code> capability is required to publish mobile
              app version updates.
            </AlertBanner>
          )}

          <div className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-[var(--line)] bg-[#FAF7F2] px-4 py-3 text-xs">
            <div className="flex items-center gap-2.5">
              <span className="inline-flex h-8 w-8 items-center justify-center rounded-full bg-[#EFE7FA] text-[#6E4D9C]">
                <Smartphone className="h-4 w-4" />
              </span>
              <div>
                <p className="m-0 font-semibold text-[var(--ink)]">
                  Firestore Path:{' '}
                  <code className="rounded bg-white px-1.5 py-0.5 text-[11px] text-[#49394F]">
                    {query.data?.firestoreDocumentPath || 'app_config/version'}
                  </code>
                </p>
                <p className="m-0 text-[11px] text-[var(--muted)]">
                  {query.data?.updatedAt
                    ? `Last updated ${new Date(query.data.updatedAt).toLocaleString()}`
                    : 'Not yet synced from Firestore'}
                </p>
              </div>
            </div>
            <div className="flex items-center gap-2">
              <StatusBadge status={form.enabled ? 'ACTIVE' : 'DISABLED'} />
              {form.forceUpdate && (
                <span className="rounded-full border border-[#E5B8B5] bg-[#FDECEC] px-2.5 py-0.5 text-[10px] font-bold uppercase tracking-wide text-[#A24B47]">
                  Force Update
                </span>
              )}
              <SecondaryButton
                type="button"
                onClick={() => void query.refetch()}
                disabled={query.isFetching}
              >
                <RefreshCw className={`h-3.5 w-3.5 ${query.isFetching ? 'animate-spin' : ''}`} />
                Refresh
              </SecondaryButton>
            </div>
          </div>

          <form
            onSubmit={(e) => {
              e.preventDefault();
              saveMutation.mutate();
            }}
            className="space-y-4"
          >
            <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
              <label className="flex cursor-pointer items-center justify-between gap-3 rounded-xl border border-[var(--line)] bg-white px-4 py-3 text-xs">
                <div>
                  <span className="block font-semibold text-[var(--ink)]">
                    Enable update prompts
                  </span>
                  <span className="block text-[11px] text-[var(--muted)]">
                    Master switch to pause or resume update popups.
                  </span>
                </div>
                <input
                  type="checkbox"
                  checked={form.enabled}
                  disabled={!canManage || query.isLoading}
                  onChange={(e) => updateField('enabled', e.target.checked)}
                  className="h-4 w-4 accent-[#6E4D9C]"
                />
              </label>

              <label className="flex cursor-pointer items-center justify-between gap-3 rounded-xl border border-[var(--line)] bg-white px-4 py-3 text-xs">
                <div>
                  <span className="block font-semibold text-[var(--ink)]">
                    Force update below latest
                  </span>
                  <span className="block text-[11px] text-[var(--muted)]">
                    Blocks app usage until users update to the latest version.
                  </span>
                </div>
                <input
                  type="checkbox"
                  checked={form.forceUpdate}
                  disabled={!canManage || query.isLoading}
                  onChange={(e) => updateField('forceUpdate', e.target.checked)}
                  className="h-4 w-4 accent-[#A24B47]"
                />
              </label>
            </div>

            <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
              <FormField
                label="Latest version"
                htmlFor="app-latest-version"
                hint="Optional update trigger (semver)"
                required
              >
                <TextInput
                  id="app-latest-version"
                  required
                  pattern="^\d+(\.\d+){1,2}$"
                  placeholder="1.0.2"
                  value={form.latestVersion}
                  disabled={!canManage || query.isLoading}
                  onChange={(e) => updateField('latestVersion', e.target.value)}
                />
              </FormField>

              <FormField
                label="Latest build #"
                htmlFor="app-latest-build"
                hint="Checked when semver matches"
                required
              >
                <TextInput
                  id="app-latest-build"
                  type="number"
                  min={0}
                  step={1}
                  required
                  value={form.latestBuildNumber}
                  disabled={!canManage || query.isLoading}
                  onChange={(e) =>
                    updateField('latestBuildNumber', Number.parseInt(e.target.value || '0', 10) || 0)
                  }
                />
              </FormField>

              <FormField
                label="Minimum version"
                htmlFor="app-min-version"
                hint="Force update below this"
                required
              >
                <TextInput
                  id="app-min-version"
                  required
                  pattern="^\d+(\.\d+){1,2}$"
                  placeholder="1.0.0"
                  value={form.minVersion}
                  disabled={!canManage || query.isLoading}
                  onChange={(e) => updateField('minVersion', e.target.value)}
                />
              </FormField>

              <FormField
                label="Minimum build #"
                htmlFor="app-min-build"
                hint="Checked when semver matches"
                required
              >
                <TextInput
                  id="app-min-build"
                  type="number"
                  min={0}
                  step={1}
                  required
                  value={form.minBuildNumber}
                  disabled={!canManage || query.isLoading}
                  onChange={(e) =>
                    updateField('minBuildNumber', Number.parseInt(e.target.value || '0', 10) || 0)
                  }
                />
              </FormField>
            </div>

            <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
              <FormField label="Dialog title" htmlFor="app-update-title" required>
                <TextInput
                  id="app-update-title"
                  required
                  maxLength={120}
                  placeholder="Update Available"
                  value={form.title}
                  disabled={!canManage || query.isLoading}
                  onChange={(e) => updateField('title', e.target.value)}
                />
              </FormField>

              <FormField
                label="Android Play Store URL"
                htmlFor="app-android-url"
                hint="Leave blank only if store listing is unavailable"
              >
                <TextInput
                  id="app-android-url"
                  type="url"
                  placeholder="https://play.google.com/store/apps/details?id=..."
                  value={form.androidStoreUrl}
                  disabled={!canManage || query.isLoading}
                  onChange={(e) => updateField('androidStoreUrl', e.target.value)}
                />
              </FormField>
            </div>

            <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
              <FormField label="Dialog message" htmlFor="app-update-message" required>
                <TextAreaField
                  id="app-update-message"
                  rows={3}
                  required
                  maxLength={500}
                  placeholder="A newer version of Miss Karnataka is available with improvements and fixes."
                  value={form.message}
                  disabled={!canManage || query.isLoading}
                  onChange={(e) => updateField('message', e.target.value)}
                />
              </FormField>

              <FormField
                label="iOS App Store URL"
                htmlFor="app-ios-url"
                hint="Paste your App Store link once published"
              >
                <TextInput
                  id="app-ios-url"
                  type="url"
                  placeholder="https://apps.apple.com/app/id..."
                  value={form.iosStoreUrl}
                  disabled={!canManage || query.isLoading}
                  onChange={(e) => updateField('iosStoreUrl', e.target.value)}
                />
              </FormField>
            </div>

            <div className="flex items-start gap-3 rounded-xl border border-[#E7DFF0] bg-[#FAF7FD] px-4 py-3 text-xs">
              <Sparkles className="mt-0.5 h-4 w-4 shrink-0 text-[#6E4D9C]" />
              <div>
                <p className="m-0 font-semibold text-[#3C2B56]">
                  Live prompt preview: {form.title || 'Update Available'}
                </p>
                <p className="mt-0.5 mb-0 text-[11px] text-[#6B5B7E]">
                  {form.message || 'A newer version of Miss Karnataka is available.'} · Latest:{' '}
                  <strong>
                    v{form.latestVersion || '—'}+{form.latestBuildNumber}
                  </strong>{' '}
                  · Min:{' '}
                  <strong>
                    v{form.minVersion || '—'}+{form.minBuildNumber}
                  </strong>{' '}
                  · Mode:{' '}
                  <strong>{form.forceUpdate ? 'Force (blocking)' : 'Optional (Later allowed)'}</strong>
                </p>
              </div>
            </div>

            <FormActions>
              {isDirty && (
                <SecondaryButton
                  type="button"
                  disabled={saveMutation.isPending}
                  onClick={() => {
                    if (!query.data) return;
                    setForm({
                      enabled: query.data.enabled,
                      latestVersion: query.data.latestVersion,
                      latestBuildNumber: query.data.latestBuildNumber,
                      minVersion: query.data.minVersion,
                      minBuildNumber: query.data.minBuildNumber,
                      forceUpdate: query.data.forceUpdate,
                      title: query.data.title,
                      message: query.data.message,
                      androidStoreUrl: query.data.androidStoreUrl,
                      iosStoreUrl: query.data.iosStoreUrl,
                    });
                  }}
                >
                  Discard Changes
                </SecondaryButton>
              )}
              <PrimaryButton
                type="submit"
                disabled={!canManage || query.isLoading || saveMutation.isPending}
              >
                <Save className="h-4 w-4" />
                {saveMutation.isPending ? 'Saving to Firestore…' : 'Save Version Config'}
              </PrimaryButton>
            </FormActions>
          </form>
        </div>
      </PanelCard>
    </div>
  );
}
