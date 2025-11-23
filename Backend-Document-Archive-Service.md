# Document Archive Service

<div align="right">

[← بازگشت به Backend](Backend-Home) | [← صفحه اصلی](Backend-Home)

</div>

---

## هدف

آرشیو و مدیریت اسناد، داکیومنت‌ها، نامه‌ها، عکس‌ها و فایل‌ها با قابلیت full-text search و versioning.

## قابلیت‌ها

### 1. File Storage

- ذخیره‌سازی فایل‌ها در Object Storage
- پشتیبانی از انواع فایل (PDF, DOCX, Images, etc.)
- Metadata management
- File organization (folders, categories)

### 2. Full-text Search

- Indexing محتوای فایل‌ها
- Search در metadata
- Advanced search queries
- Faceted search

### 3. Document Management

- Categorization و tagging
- Access control
- Document versioning integration
- Document lifecycle management

### 4. Processing

- Thumbnail generation برای images
- Preview generation برای documents
- OCR برای scanned documents
- Metadata extraction

## تکنولوژی‌ها

### Storage

- **MinIO**: S3-compatible object storage (self-hosted)
- **AWS S3**: Cloud storage
- **Azure Blob Storage**: جایگزین Azure
- **Local File System**: برای development

### Search

- **Elasticsearch**: برای full-text search
- **Apache Solr**: جایگزین Elasticsearch
- **PostgreSQL Full-text Search**: برای simple search

### Processing

- **Apache Tika**: برای metadata extraction
- **ImageMagick**: برای image processing
- **Tesseract OCR**: برای OCR
- **PDFBox**: برای PDF processing

## ساختار Service

```
document-archive-service/
├── storage/
│   ├── s3/
│   ├── minio/
│   └── local/
├── search/
│   ├── elasticsearch/
│   └── indexing/
├── processing/
│   ├── thumbnail/
│   ├── preview/
│   └── ocr/
└── metadata/
    ├── extraction/
    └── management/
```

## API Endpoints

### File Operations

- `POST /api/documents/upload` - آپلود فایل
- `GET /api/documents/{id}` - دریافت فایل
- `DELETE /api/documents/{id}` - حذف فایل
- `GET /api/documents/{id}/download` - دانلود فایل

### Search

- `GET /api/documents/search` - جستجوی فایل‌ها
- `GET /api/documents/{id}/content` - محتوای فایل (برای search)

### Metadata

- `GET /api/documents/{id}/metadata` - دریافت metadata
- `PUT /api/documents/{id}/metadata` - به‌روزرسانی metadata
- `POST /api/documents/{id}/tags` - اضافه کردن tag

### Processing

- `GET /api/documents/{id}/thumbnail` - دریافت thumbnail
- `GET /api/documents/{id}/preview` - دریافت preview
- `POST /api/documents/{id}/ocr` - OCR processing

## Document Versioning

Integration با Document Versioning Service:

- هر نسخه جدید به عنوان یک document جدید ذخیره می‌شود
- Link بین versions
- Version history

## Access Control

- Role-based access control (RBAC)
- Permission management
- Audit logging
- Encryption برای sensitive documents

## Configuration

```yaml
document-archive:
  storage:
    type: minio
    minio:
      endpoint: http://localhost:9000
      access-key: ${MINIO_ACCESS_KEY}
      secret-key: ${MINIO_SECRET_KEY}
      bucket: documents
  search:
    elasticsearch:
      hosts: http://localhost:9200
  processing:
    thumbnail:
      enabled: true
      sizes: [100x100, 200x200, 500x500]
    ocr:
      enabled: true
      language: fas,eng
```

## Integration با سایر سرویس‌ها

- Integration با Document Versioning Service
- Integration با eSignature Service (برای signed documents)
- Integration با Report Manager (برای report attachments)
- Integration با Messaging Service (برای email attachments)

## لینک‌های مفید

- [MinIO Documentation](https://min.io/docs/)
- [AWS S3 Documentation](https://docs.aws.amazon.com/s3/)
- [Elasticsearch Documentation](https://www.elastic.co/guide/en/elasticsearch/reference/current/index.html)
- [Apache Tika Documentation](https://tika.apache.org/)
- [ImageMagick Documentation](https://imagemagick.org/script/index.php)
- [Tesseract OCR Documentation](https://github.com/tesseract-ocr/tesseract)
- [PDFBox Documentation](https://pdfbox.apache.org/)
- [Object Storage Best Practices](https://www.min.io/resources/docs/Object-Storage-Checklist)

---

<div align="center">

[↑ بازگشت به بالا](#document-archive-service) | [← بازگشت به Backend](Backend-Home) | [← صفحه اصلی](Backend-Home)

</div>

