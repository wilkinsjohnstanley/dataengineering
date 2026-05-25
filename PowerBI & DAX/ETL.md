# ETL — Extract, Transform, Load

ETL is the fundamental pattern for getting data from where it lives into where you need it. Every time you pull data into Power BI, you're doing ETL whether you realize it or not.

## The Three Steps

### Extract

Pull raw data from a source. That source could be a CSV on your desktop, a SQL Server database, an API, a SharePoint list — whatever. At this stage you're just grabbing the data as-is.

In Power BI, this is the **Get Data** step. You pick a connector, point it at your source, and Power BI reads it in.

### Transform

Clean and reshape the data so it's actually usable. Raw data is messy — wrong types, extra columns, missing values, inconsistent formatting. This is where you fix all of that.

In Power BI, this happens in the **Power Query Editor**. When you click "Transform Data" after connecting to a source, you're in the Transform phase. Every operation you perform (remove columns, filter rows, change types, merge tables) is a transformation step.

### Load

Push the cleaned data into its destination — in this case, the Power BI data model. Once loaded, the data is ready for building relationships, writing DAX measures, and creating visuals.

In Power BI, this is the **Close & Apply** button in Power Query. It executes all your transformation steps and loads the result into the model.

## Why It Matters

Without ETL, you'd be trying to build reports on top of raw, messy data. You'd have columns you don't need, rows that should be filtered out, types that don't match, and tables that aren't related to each other. ETL is what turns a pile of raw data into something you can actually analyze.

## ETL vs. ELT

You'll sometimes see **ELT** (Extract, Load, Transform) — same letters, different order. The difference is *where* the transformation happens:

- **ETL**: Transform the data before loading it into the destination. Power BI's Power Query works this way — you clean it up, then load it into the model.
- **ELT**: Load the raw data first, then transform it inside the destination system. This is common with cloud data warehouses (Snowflake, BigQuery) where the destination is powerful enough to handle the transformation itself.

For Power BI Desktop, you're doing ETL. The Power Query Editor is your transformation layer, and it runs before the data ever hits the model.
