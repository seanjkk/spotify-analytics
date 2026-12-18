import duckdb

con = duckdb.connect("spotify.duckdb")
con.execute("""
    create or replace table raw_streams as
    select * from read_json_auto('data/raw/Streaming_History_Audio_*.json', union_by_name=true)
""")

# Drop columns that identify you before dbt ever sees them
for col in ["ip_addr", "ip_addr_decrypted", "user_agent_decrypted", "username"]:
    try:
        con.execute(f"alter table raw_streams drop column {col}")
    except duckdb.Error:
        pass  # column not in this export version

print(con.execute("select count(*) from raw_streams").fetchone())
print(con.execute("describe raw_streams").fetchall())