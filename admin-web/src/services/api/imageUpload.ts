const maxUploadBytes = 5 * 1024 * 1024;
const maxImageEdge = 2048;
const supportedImageTypes = new Set(['image/jpeg', 'image/png', 'image/webp']);

export async function compressImageForUpload(file: File): Promise<File> {
  if (!supportedImageTypes.has(file.type)) {
    throw new Error('Choose a JPEG, PNG or WebP image.');
  }
  if (file.size === 0 || file.size > maxUploadBytes) {
    throw new Error('Choose an image up to 5 MB.');
  }

  let bitmap: ImageBitmap;
  try {
    bitmap = await createImageBitmap(file);
  } catch {
    throw new Error('The selected file is not a valid image.');
  }

  try {
    if (bitmap.width * bitmap.height > 40_000_000) {
      throw new Error('Home Banner images must contain at most 40 megapixels.');
    }
    const scale = Math.min(1, maxImageEdge / Math.max(bitmap.width, bitmap.height));
    const canvas = document.createElement('canvas');
    canvas.width = Math.max(1, Math.round(bitmap.width * scale));
    canvas.height = Math.max(1, Math.round(bitmap.height * scale));
    const context = canvas.getContext('2d');
    if (!context) throw new Error('Image compression is unavailable in this browser.');

    context.fillStyle = '#fff';
    context.fillRect(0, 0, canvas.width, canvas.height);
    context.drawImage(bitmap, 0, 0, canvas.width, canvas.height);

    for (const quality of [0.82, 0.72, 0.62]) {
      const blob = await new Promise<Blob | null>((resolve) =>
        canvas.toBlob(resolve, 'image/jpeg', quality),
      );
      if (blob && blob.size <= maxUploadBytes) {
        const name = file.name.replace(/\.[^.]+$/, '') || 'banner';
        return new File([blob], `${name}.jpg`, {
          type: 'image/jpeg',
          lastModified: Date.now(),
        });
      }
    }
    throw new Error('Image is too large to compress for upload.');
  } finally {
    bitmap.close();
  }
}
