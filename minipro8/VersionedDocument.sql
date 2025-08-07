CREATE TABLE documents (
    doc_id SERIAL PRIMARY KEY,
    doc_name VARCHAR(255) NOT NULL
);

CREATE TABLE document_versions (
    version_id SERIAL PRIMARY KEY,
    doc_id INT REFERENCES documents(doc_id),
    version_number INT NOT NULL,
    content TEXT,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE document_dependencies (
    doc_id INT REFERENCES documents(doc_id),
    depends_on_doc_id INT REFERENCES documents(doc_id),
    PRIMARY KEY (doc_id, depends_on_doc_id)
);
SELECT 
    dv.doc_id,
    d.doc_name,
    dv.version_number,
    dv.content,
    ROW_NUMBER() OVER (PARTITION BY dv.doc_id ORDER BY dv.version_number DESC) AS version_rank
FROM 
    document_versions dv
JOIN 
    documents d ON d.doc_id = dv.doc_id;
SELECT 
    dv.doc_id,
    d.doc_name,
    dv.version_number,
    dv.content AS current_content,
    LAG(dv.content) OVER (PARTITION BY dv.doc_id ORDER BY dv.version_number) AS previous_content
FROM 
    document_versions dv
JOIN 
    documents d ON d.doc_id = dv.doc_id;
WITH RECURSIVE dependency_chain AS (
    SELECT 
        doc_id,
        depends_on_doc_id,
        1 AS level
    FROM 
        document_dependencies
    UNION
    SELECT 
        d.doc_id,
        dd.depends_on_doc_id,
        level + 1
    FROM 
        dependency_chain d
    JOIN 
        document_dependencies dd ON d.depends_on_doc_id = dd.doc_id
)
SELECT * FROM dependency_chain ORDER BY doc_id, level;
-- Current versions (latest per document)
WITH ranked_versions AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY doc_id ORDER BY version_number DESC) AS rn
    FROM document_versions
)
SELECT * 
FROM ranked_versions 
WHERE rn = 1;

-- Outdated versions (not latest)
WITH ranked_versions AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY doc_id ORDER BY version_number DESC) AS rn
    FROM document_versions
)
SELECT * 
FROM ranked_versions 
WHERE rn > 1;

-- Broken versions (e.g. content IS NULL or blank)
SELECT *
FROM document_versions
WHERE content IS NULL OR TRIM(content) = '';
