ALTER TABLE clean.transactions ADD COLUMN IF NOT EXISTS residential_benchmark_ok boolean;

UPDATE clean.transactions
SET residential_benchmark_ok = COALESCE(price_benchmark_ok AND property_usage = 'Residential', FALSE);