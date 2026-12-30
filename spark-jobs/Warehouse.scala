import org.apache.spark.sql.SparkSession
import java.sql.DriverManager
import java.io.PrintWriter
import scala.io.Source

object Warehouse {
  def main(args:Array[String]):Unit={
    val spark=SparkSession.builder.appName("Ecommerce offline warehouse")
      .config("spark.sql.warehouse.dir","hdfs://engine:8020/hive")
      .config("spark.hadoop.javax.jdo.option.ConnectionURL","jdbc:derby:/warehouse/metastore;create=true")
      .config("spark.sql.session.timeZone","Asia/Shanghai")
      .config("spark.sql.shuffle.partitions","8")
      .config("spark.sql.sources.partitionOverwriteMode","dynamic")
      .config("spark.sql.ansi.enabled","false").enableHiveSupport().getOrCreate()
    spark.sparkContext.setLogLevel("WARN")
    def sql(q:String)=spark.sql(q)
    sql("CREATE DATABASE IF NOT EXISTS shop")
    sql("USE shop")
    // 重建派生的托管表，保留外部表和原始文件。仅发布完整的新版本。
    for(file<-new java.io.File("/work/sql").listFiles.filter(_.getName.endsWith(".sql")).sortBy(_.getName)){
      val src=Source.fromFile(file,"UTF-8")
      val commands=try src.getLines.filterNot(_.trim.startsWith("--")).mkString("\n").split(";") finally src.close()
      for(q<-commands.map(_.trim).filter(_.nonEmpty)){
        if(q.startsWith("CREATE TABLE d") || q.startsWith("CREATE TABLE ads_")){
          val name=q.split(" ")(2)
          sql("DROP TABLE IF EXISTS "+name)
        }
        println("STEP "+q.take(65))
        sql(q).collect()
      }
    }
    val tabs=sql("show tables").collect.filterNot(_.getBoolean(2)).map(_.getString(1)).sorted
    val schema=new PrintWriter("data/schema.tsv","UTF-8")
    for(t<-tabs){
      val df=spark.table(t)
      val n=df.count
      println(s"ROWS $t $n")
      df.schema.fields.foreach(f=>schema.println(Seq(t,n,f.name,f.dataType.simpleString).mkString("\t")))
    }
    schema.close()
    require(sql("select sum(records) from ads_quality").first.getLong(0)==spark.table("ods_log").count)
    require(spark.table("dwd_wide").count==spark.table("dwd_event").count)
    // 关闭自适应合并以固定分区数量。预热后交替运行，比较完整结果而非仅行数。
    spark.conf.set("spark.sql.adaptive.enabled","false")
    sql("CACHE TABLE hot AS SELECT product_id,event_id FROM dwd_event WHERE behavior_type='click'")
    val base="SELECT product_id,count(*) n FROM hot GROUP BY product_id"
    val salt="""SELECT product_id,sum(n) n FROM (SELECT product_id,
      if(product_id=1,pmod(xxhash64(event_id),8),0) bucket,count(*) n
      FROM hot GROUP BY product_id,2) a GROUP BY product_id"""
    val ref=sql(base).collect.toSet
    val bench=new PrintWriter("data/benchmark.csv")
    bench.println("round,method,elapsed_ms")
    for(i<-0 to 5; q<-if(i%2==0) List(base,salt) else List(salt,base)){
      val start=System.nanoTime
      val df=sql(q)
      val result=df.collect()
      val ms=(System.nanoTime-start)/1000000
      require(result.toSet==ref)
      val method=if(q==base) "base" else "salt"
      if(i==0){
        val plan=new PrintWriter("data/"+method+".plan")
        plan.println(df.queryExecution.executedPlan.toString);plan.close()
      }else bench.println(s"$i,$method,$ms")
    }
    bench.close()
    sql("SELECT product_id,count(*) clicks FROM hot GROUP BY product_id ORDER BY clicks DESC").show(5)
    // 用同一条 RENAME TABLE 切换所有报表，读者不会看到写入一半的中间表。
    val url="jdbc:mysql://mysql:3306/ecommerce?allowPublicKeyRetrieval=true&useSSL=false&serverTimezone=Asia/Shanghai"
    val props=new java.util.Properties()
    props.setProperty("user","analyst");props.setProperty("password",sys.env("MYSQL_PASSWORD"))
    props.setProperty("driver","com.mysql.cj.jdbc.Driver")
    val conn=DriverManager.getConnection(url,props)
    val stmt=conn.createStatement()
    val ads=tabs.filter(_.startsWith("ads_"))
    val moves=ads.flatMap{t=>
      spark.table(t).coalesce(1).write.mode("overwrite").jdbc(url,t+"_next",props)
      stmt.execute(s"DROP TABLE IF EXISTS ${t}_old")
      val rs=stmt.executeQuery(s"SHOW TABLES LIKE '$t'")
      val exists=rs.next();rs.close()
      (if(exists) List(s"$t TO ${t}_old") else Nil) :+ s"${t}_next TO $t"
    }
    stmt.execute("RENAME TABLE "+moves.mkString(","))
    ads.foreach(t=>stmt.execute(s"DROP TABLE IF EXISTS ${t}_old"))
    conn.close()
    println("PUBLISHED "+ads.mkString(","))
    spark.stop()
  }
}
