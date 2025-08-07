declare @termo varchar(20) = '';
declare @sql NVARCHAR(MAX) = '';
declare @dbName SYSNAME;

SET @termo = UPPER(@termo);

DECLARE db_cursor CURSOR FOR
SELECT name 
FROM sys.databases
WHERE state_desc = 'ONLINE'
AND name NOT IN ('master', 'tempdb', 'model', 'msdb');
OPEN db_cursor;
FETCH NEXT FROM db_cursor INTO @dbName;
WHILE @@FETCH_STATUS = 0
BEGIN
	SET @sql += '
		SELECT database_name = ''' + @dbName + '''
			, schema_name = s.name COLLATE SQL_Latin1_General_CP1_CI_AS
			, object_name =  o.name COLLATE SQL_Latin1_General_CP1_CI_AS
			, type_desc = o.type_desc COLLATE SQL_Latin1_General_CP1_CI_AS
			, full_object_name = CONCAT(''[' + @dbName + '].'', s.name, ''.'', o.name) COLLATE SQL_Latin1_General_CP1_CI_AS
			, definition = m.definition COLLATE SQL_Latin1_General_CP1_CI_AS
		FROM [' + @dbName + '].sys.sql_modules m WITH(NOLOCK)
		JOIN [' + @dbName + '].sys.objects o WITH(NOLOCK) ON m.object_id = o.object_id
		JOIN [' + @dbName + '].sys.schemas s WITH(NOLOCK) ON o.schema_id = s.schema_id
		WHERE UPPER(m.definition) LIKE ''%' + @termo + '%''
		AND o.type IN (''P'', ''FN'', ''IF'', ''TF'', ''TR'')
		UNION ALL';

	FETCH NEXT FROM db_cursor INTO @dbName;
END;
CLOSE db_cursor;
DEALLOCATE db_cursor;

	-- Busca nos jobs
SET @sql += '
	SELECT database_name = ''SQL JOB''
		, schema_name = ''SQL JOB''
		, object_name = j.name COLLATE SQL_Latin1_General_CP1_CI_AS
		, type_desc = ''SQL_AGENT_JOB''
		, full_object_name = CONCAT(''[msdb].dbo.'', j.name, ''.step'', s.step_id) COLLATE SQL_Latin1_General_CP1_CI_AS
		, definition = s.command COLLATE SQL_Latin1_General_CP1_CI_AS
	FROM msdb.dbo.sysjobs j WITH(NOLOCK)
	JOIN msdb.dbo.sysjobsteps s WITH(NOLOCK) ON j.job_id = s.job_id
	WHERE UPPER(s.command) LIKE ''%' + @termo + '%''
	OR UPPER(j.name) LIKE ''%' + @termo + '%''
	OR UPPER(s.step_name) LIKE ''%' + @termo + '%''';

-- Executa a query montada
EXEC sp_executesql @sql;