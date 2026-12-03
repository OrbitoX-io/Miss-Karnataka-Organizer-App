'use client';

import React, { useState, type ReactNode } from 'react';
import {
  flexRender,
  getCoreRowModel,
  getSortedRowModel,
  useReactTable,
  type ColumnDef,
  type SortingState,
  type VisibilityState
} from '@tanstack/react-table';
import { ArrowDown, ArrowUp, ArrowUpDown, ChevronLeft, ChevronRight, Columns3, Search } from 'lucide-react';
import { EmptyState, ErrorState, TableSkeleton } from '../feedback/States';

export function SearchInput({
  value,
  onChange,
  placeholder = 'Search…',
  ariaLabel = 'Search'
}: {
  value: string;
  onChange: (next: string) => void;
  placeholder?: string;
  ariaLabel?: string;
}) {
  return (
    <label className="flex h-10 w-full items-center gap-2.5 rounded-[10px] border border-[#E5DCE8] bg-[#FAF8FB] px-3 text-sm text-[var(--ink)] sm:w-72">
      <Search className="h-4 w-4 shrink-0 text-[var(--muted)]" aria-hidden="true" />
      <input
        type="search"
        value={value}
        onChange={(e) => onChange(e.target.value)}
        placeholder={placeholder}
        aria-label={ariaLabel}
        className="w-full border-0 bg-transparent text-xs text-[var(--ink)] placeholder:text-[var(--subtle)] focus:outline-none"
      />
    </label>
  );
}

export function DataTable<TData>({
  data,
  columns,
  isLoading,
  error,
  onRetry,
  emptyTitle = 'No records found',
  emptyDescription = 'Try adjusting your active filters or check back after new activity.',
  showPalaceInEmpty = false,
  toolbar,
  pagination,
  enableColumnToggle = true,
  onRowClick
}: {
  data: TData[];
  columns: ColumnDef<TData, unknown>[];
  isLoading?: boolean;
  error?: unknown;
  onRetry?: () => void;
  emptyTitle?: string;
  emptyDescription?: string;
  showPalaceInEmpty?: boolean;
  toolbar?: ReactNode;
  pagination?: {
    hasNext: boolean;
    hasPrevious?: boolean;
    onNext: () => void;
    onPrevious?: () => void;
    pageLabel?: string;
  };
  enableColumnToggle?: boolean;
  onRowClick?: (row: TData) => void;
}) {
  const [sorting, setSorting] = useState<SortingState>([]);
  const [columnVisibility, setColumnVisibility] = useState<VisibilityState>({});
  const [columnsMenuOpen, setColumnsMenuOpen] = useState(false);

  const table = useReactTable({
    data,
    columns,
    state: { sorting, columnVisibility },
    onSortingChange: setSorting,
    onColumnVisibilityChange: setColumnVisibility,
    getCoreRowModel: getCoreRowModel(),
    getSortedRowModel: getSortedRowModel()
  });

  return (
    <div className="space-y-3">
      {(toolbar || enableColumnToggle) && (
        <div className="flex flex-wrap items-center justify-between gap-3">
          <div className="flex flex-1 flex-wrap items-center gap-2.5">{toolbar}</div>
          {enableColumnToggle && (
            <div className="relative">
              <button
                type="button"
                onClick={() => setColumnsMenuOpen((v) => !v)}
                className="inline-flex h-10 items-center gap-1.5 rounded-[10px] border border-[#E5DCE8] bg-white px-3 text-xs font-medium text-[#5E4A68] hover:bg-[#FAF7FB]"
              >
                <Columns3 className="h-3.5 w-3.5" aria-hidden="true" />
                Columns
              </button>
              {columnsMenuOpen && (
                <div className="absolute right-0 z-20 mt-1.5 w-52 rounded-xl border border-[var(--line)] bg-white p-2 shadow-lg">
                  {table.getAllLeafColumns().map((col) => {
                    if (!col.getCanHide()) return null;
                    const headerText =
                      typeof col.columnDef.header === 'string' ? col.columnDef.header : col.id;
                    return (
                      <label
                        key={col.id}
                        className="flex cursor-pointer items-center gap-2 rounded-lg px-2 py-1.5 text-xs text-[var(--ink)] hover:bg-[#F7F3F9]"
                      >
                        <input
                          type="checkbox"
                          checked={col.getIsVisible()}
                          onChange={col.getToggleVisibilityHandler()}
                          className="accent-[#7955A5]"
                        />
                        <span>{headerText}</span>
                      </label>
                    );
                  })}
                </div>
              )}
            </div>
          )}
        </div>
      )}

      {error ? (
        <ErrorState error={error} onRetry={onRetry} />
      ) : isLoading ? (
        <div className="rounded-[15px] border border-[var(--line)] bg-[var(--white)]">
          <TableSkeleton rows={6} columns={Math.min(columns.length, 6)} />
        </div>
      ) : data.length === 0 ? (
        <EmptyState
          title={emptyTitle}
          description={emptyDescription}
          showPalace={showPalaceInEmpty}
        />
      ) : (
        <div className="overflow-hidden rounded-[15px] border border-[var(--line)] bg-[var(--white)] shadow-[var(--shadow-card)]">
          <div className="overflow-x-auto">
            <table className="w-full min-w-[680px] border-collapse text-left">
              <thead>
                {table.getHeaderGroups().map((headerGroup) => (
                  <tr key={headerGroup.id} className="border-b border-[var(--line)] bg-[#F8F5F9]">
                    {headerGroup.headers.map((header) => {
                      const sorted = header.column.getIsSorted();
                      const canSort = header.column.getCanSort();
                      return (
                        <th
                          key={header.id}
                          scope="col"
                          className="px-4 py-3 text-[10px] font-bold tracking-[0.09em] text-[#8E8193] uppercase whitespace-nowrap"
                        >
                          {header.isPlaceholder ? null : canSort ? (
                            <button
                              type="button"
                              onClick={header.column.getToggleSortingHandler()}
                              className="inline-flex items-center gap-1 font-bold text-[#8E8193] hover:text-[var(--ink)]"
                            >
                              {flexRender(header.column.columnDef.header, header.getContext())}
                              {sorted === 'asc' ? (
                                <ArrowUp className="h-3 w-3" />
                              ) : sorted === 'desc' ? (
                                <ArrowDown className="h-3 w-3" />
                              ) : (
                                <ArrowUpDown className="h-3 w-3 opacity-50" />
                              )}
                            </button>
                          ) : (
                            flexRender(header.column.columnDef.header, header.getContext())
                          )}
                        </th>
                      );
                    })}
                  </tr>
                ))}
              </thead>
              <tbody className="divide-y divide-[#F0ECF1]">
                {table.getRowModel().rows.map((row) => (
                  <tr
                    key={row.id}
                    onClick={onRowClick ? () => onRowClick(row.original) : undefined}
                    className={`transition-colors ${
                      onRowClick ? 'cursor-pointer hover:bg-[#FAF7FB]' : 'hover:bg-[#FCFAFC]'
                    }`}
                  >
                    {row.getVisibleCells().map((cell) => (
                      <td
                        key={cell.id}
                        className="px-4 py-3.5 text-xs text-[#4C3E54] align-middle"
                      >
                        {flexRender(cell.column.columnDef.cell, cell.getContext())}
                      </td>
                    ))}
                  </tr>
                ))}
              </tbody>
            </table>
          </div>

          {pagination && (
            <div className="flex flex-wrap items-center justify-between gap-3 border-t border-[var(--line)] bg-[#FCFAFC] px-4 py-3 text-xs text-[var(--muted)]">
              <span>{pagination.pageLabel || `Showing ${data.length} records`}</span>
              <div className="flex items-center gap-2">
                {pagination.onPrevious && (
                  <button
                    type="button"
                    disabled={!pagination.hasPrevious}
                    onClick={pagination.onPrevious}
                    className="inline-flex items-center gap-1 rounded-lg border border-[#E5DCE8] bg-white px-3 py-1.5 text-xs font-medium text-[#5E4A68] hover:bg-[#F7F3F9] disabled:cursor-not-allowed disabled:opacity-45"
                  >
                    <ChevronLeft className="h-3.5 w-3.5" />
                    Previous
                  </button>
                )}
                <button
                  type="button"
                  disabled={!pagination.hasNext}
                  onClick={pagination.onNext}
                  className="inline-flex items-center gap-1 rounded-lg border border-[#E5DCE8] bg-white px-3 py-1.5 text-xs font-medium text-[#5E4A68] hover:bg-[#F7F3F9] disabled:cursor-not-allowed disabled:opacity-45"
                >
                  Next page
                  <ChevronRight className="h-3.5 w-3.5" />
                </button>
              </div>
            </div>
          )}
        </div>
      )}
    </div>
  );
}
