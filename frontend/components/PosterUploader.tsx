/* eslint-disable @next/next/no-img-element -- native img is required for QR/data/user-provided image sources. */
"use client";

import { ChangeEvent, useRef, useState } from "react";
import { api } from "@/lib/api";
import { usePresentationLanguage } from "@/lib/usePresentationLanguage";

type PosterUploadResponse = {
  url: string;
  fileName: string;
  size: number;
};

type Props = {
  value: string;
  onChange: (url: string) => void;
};

const MAX_BYTES = 5 * 1024 * 1024;
const ACCEPTED_TYPES = new Set(["image/jpeg", "image/png", "image/webp"]);

export default function PosterUploader({ value, onChange }: Props) {
  const { t } = usePresentationLanguage();
  const inputRef = useRef<HTMLInputElement>(null);
  const [uploading, setUploading] = useState(false);
  const [error, setError] = useState("");
  // A delayed error from the previous movie must not hide the newly uploaded image.
  const [failedSrc, setFailedSrc] = useState("");
  const [retry, setRetry] = useState({ url: "", attempt: 0 });
  const attempt = retry.url === value ? retry.attempt : 0;
  const previewSrc = attempt && /^\/uploads\/movies\/[^?#]+$/.test(value)
    ? value + "?preview=" + attempt
    : value;
  const [selectedFileName, setSelectedFileName] = useState("");

  async function upload(file: File) {
    setError("");
    setFailedSrc("");

    if (file.size > MAX_BYTES) {
      setError(t("Ảnh áp phích tối đa 5 MB.", "Poster image must be 5 MB or smaller."));
      return;
    }
    if (file.type && !ACCEPTED_TYPES.has(file.type)) {
      setError(t("Chỉ hỗ trợ JPG, PNG hoặc WebP.", "Only JPG, PNG, or WebP is supported."));
      return;
    }

    const form = new FormData();
    form.append("file", file);

    setUploading(true);
    try {
      const result = await api<PosterUploadResponse>("/admin/uploads/posters", {
        method: "POST",
        body: form,
      });
      setFailedSrc("");
      setRetry({ url: "", attempt: 0 });
      onChange(result.url);
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setUploading(false);
      if (inputRef.current) inputRef.current.value = "";
    }
  }

  function chooseFile(e: ChangeEvent<HTMLInputElement>) {
    const file = e.target.files?.[0];
    if (file) { setSelectedFileName(file.name); void upload(file); }
  }

  function clearPoster() {
    onChange("");
    setError("");
    setFailedSrc("");
    if (inputRef.current) inputRef.current.value = "";
    setSelectedFileName("");
  }

  return (
    <div className="space-y-3 rounded-xl border border-slate-700 bg-slate-950/40 p-3">
      <div>
        <div className="text-sm font-semibold">{t("Áp phích phim", "Movie poster")}</div>
        <div className="mt-1 text-xs text-slate-400">{t("Tải JPG, PNG hoặc WebP từ máy, tối đa 5 MB.", "Upload JPG, PNG, or WebP from your computer, up to 5 MB.")}</div>
      </div>

      <input
        ref={inputRef}
        className="sr-only"
        data-testid="movie-poster-file-input"
        type="file"
        accept="image/jpeg,image/png,image/webp,.jpg,.jpeg,.png,.webp"
        onChange={chooseFile}
        disabled={uploading}
      />
      <div className="flex min-w-0 items-center gap-3">
        <button type="button" className="btn btn-secondary shrink-0" disabled={uploading} onClick={() => inputRef.current?.click()}>
          {t("Chọn tệp", "Choose file")}
        </button>
        <span className="min-w-0 truncate text-sm text-slate-400" data-testid="movie-poster-file-name">
          {selectedFileName || t("Chưa chọn tệp", "No file selected")}
        </span>
      </div>

      {uploading && <div className="text-sm text-amber-300">{t("Đang tải áp phích lên...", "Uploading poster...")}</div>}
      {error && <div className="text-sm text-rose-300">{error}</div>}

      <div className="text-xs text-slate-500">{t("Hoặc nhập đường dẫn ảnh có sẵn:", "Or enter an existing image URL:")}</div>
      <input
        className="input"
        placeholder={t("https://... hoặc /uploads/movies/...", "https://... or /uploads/movies/...")}
        value={value}
        disabled={uploading}
        onChange={(e) => {
          setError("");
          setSelectedFileName("");
          setRetry({ url: "", attempt: 0 });
          onChange(e.target.value);
          setFailedSrc("");
        }}
      />

      {value && (
        <div className="space-y-2">
          <div className="overflow-hidden rounded-xl border border-slate-700 bg-black/30">
            {failedSrc !== previewSrc ? (
              <img
                key={previewSrc + ":" + attempt}
                src={previewSrc}
                alt={t("Xem trước áp phích", "Poster preview")}
                className="h-64 w-full object-contain"
                onError={() => setFailedSrc(previewSrc)}
              />
            ) : (
              <div className="flex min-h-40 flex-col items-center justify-center gap-3 p-4 text-center text-sm">
                <p role="status" className="text-rose-300">
                  {t("Chưa mở được ảnh xem trước. Hãy thử lại hoặc kiểm tra đường dẫn.", "Preview unavailable. Retry or check the image URL.")}
                </p>
                <button
                  type="button"
                  className="btn btn-secondary"
                  disabled={uploading}
                  onClick={() => {
                    setRetry({ url: value, attempt: attempt + 1 });
                    setFailedSrc("");
                  }}
                >
                  {t("Thử lại", "Retry")}
                </button>
              </div>
            )}
          </div>
          {failedSrc !== previewSrc && !uploading && !error && (
            <p className="text-xs text-slate-300">
              {t("Bấm Lưu ở cuối biểu mẫu để cập nhật áp phích cho phim.", "Click Save at the bottom of the form to update the movie poster.")}
            </p>
          )}
          <button type="button" className="btn btn-secondary w-full" onClick={clearPoster} disabled={uploading}>
            {t("Gỡ áp phích khỏi phim", "Remove poster from movie")}
          </button>
        </div>
      )}
    </div>
  );
}
