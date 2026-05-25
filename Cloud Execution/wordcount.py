from pyspark.sql import SparkSession

spark = SparkSession.builder.appName("wordcount").getOrCreate()

df = spark.read.text("s3://2403-emr-demo-bucket/lorem_ipsum.txt")
counts = (
    df.selectExpr("explode(split(value, ' ')) as word")
      .groupBy("word")
      .count()
      .orderBy("count", ascending=False)
)

counts.write.mode("overwrite").parquet("s3://2403-emr-demo-bucket/parquet_output/")
spark.stop()