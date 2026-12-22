CREATE TABLE staging.lookup_groups_raw (
  group_id text, name_ar text, name_en text, load_timestamp text
);

CREATE TABLE staging.lookup_procedures_raw (
  group_id text, is_pre_registration text, name_ar text, name_en text,
  procedure_id text, load_timestamp text
);

CREATE TABLE staging.projects_raw (
  area_id text, area_name_ar text, area_name_en text, cancellation_date text,
  completion_date text, developer_id text, developer_name text, developer_number text,
  escrow_agent_id text, escrow_agent_name text, master_developer_id text,
  master_developer_name text, master_developer_number text, master_project_ar text,
  master_project_en text, no_of_buildings text, no_of_lands text, no_of_units text,
  no_of_villas text, percent_completed text, project_classification_ar text,
  project_classification_id text, project_description_ar text, project_description_en text,
  project_end_date text, project_id text, project_name text, project_number text,
  project_start_date text, project_status text, project_status_ar text,
  project_type_ar text, project_type_id text, property_id text,
  zoning_authority_ar text, zoning_authority_en text, zoning_authority_id text,
  load_timestamp text
);

CREATE TABLE staging.transactions_raw (
  actual_worth text, area_id text, area_name_ar text, area_name_en text,
  building_name_ar text, building_name_en text, has_parking text, instance_date text,
  master_project_ar text, master_project_en text, meter_rent_price text, meter_sale_price text,
  nearest_landmark_ar text, nearest_landmark_en text, nearest_mall_ar text, nearest_mall_en text,
  nearest_metro_ar text, nearest_metro_en text, no_of_parties_role_1 text,
  no_of_parties_role_2 text, no_of_parties_role_3 text, procedure_area text, procedure_id text,
  procedure_name_ar text, procedure_name_en text, project_name_ar text, project_name_en text,
  project_number text, property_sub_type_ar text, property_sub_type_en text,
  property_sub_type_id text, property_type_ar text, property_type_en text, property_type_id text,
  property_usage_ar text, property_usage_en text, reg_type_ar text, reg_type_en text,
  reg_type_id text, rent_value text, rooms_ar text, rooms_en text, transaction_id text,
  trans_group_ar text, trans_group_en text, trans_group_id text, load_timestamp text
);