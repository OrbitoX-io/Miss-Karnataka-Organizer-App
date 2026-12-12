import { ApiClientError } from './api-client';

export function getErrorMessage(error: unknown, fallback = 'Something went wrong.'): string {
  if (error instanceof ApiClientError) {
    return error.message;
  }
  if (error instanceof Error && error.message) {
    return error.message;
  }
  return fallback;
}

export function isPermissionError(error: unknown): boolean {
  return (
    error instanceof ApiClientError && (error.status === 403 || error.code === 'PERMISSION_DENIED')
  );
}
