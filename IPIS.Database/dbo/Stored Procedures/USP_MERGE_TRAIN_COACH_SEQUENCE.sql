
CREATE PROCEDURE [dbo].[USP_MERGE_TRAIN_COACH_SEQUENCE]
    @MergingTrainNumber NVARCHAR(20),
    @SelectedTrainNumber NVARCHAR(20),
    @Position INT,
    @MergedTrainEnglish NVARCHAR(200),
    @MergedTrainHindi NVARCHAR(200),
    @MergedTrainRegional NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @SelectedSequence NVARCHAR(MAX);
    DECLARE @ExistingSequence NVARCHAR(MAX);
    DECLARE @FinalSequence NVARCHAR(MAX);

    -- Check input
    IF ISNULL(LTRIM(RTRIM(@MergingTrainNumber)), '') = ''
       OR ISNULL(LTRIM(RTRIM(@SelectedTrainNumber)), '') = ''
    BEGIN
        SELECT 0 AS Result;
        RETURN;
    END;

    -- Cannot merge same train
    IF @MergingTrainNumber = @SelectedTrainNumber
    BEGIN
        SELECT 0 AS Result;
        RETURN;
    END;

    -- Get selected train coach sequence
    SELECT @SelectedSequence = LTRIM(RTRIM(COACH_SEQUENCE))
    FROM TRAINMASTER
    WHERE TRAIN_NUMBER = @SelectedTrainNumber;

    -- Selected train must have coaches
    IF ISNULL(LTRIM(RTRIM(@SelectedSequence)), '') = ''
    BEGIN
        SELECT 0 AS Result;
        RETURN;
    END;

    -- Get merging train existing coach sequence
    SELECT @ExistingSequence = LTRIM(RTRIM(COACH_SEQUENCE))
    FROM TRAINUPDATEDDATA
    WHERE TRAIN_NUMBER = @MergingTrainNumber;

    -- =====================================================
    -- MERGING TRAIN HAS NO COACHES
    -- Directly add selected train coaches from starting
    -- =====================================================
    IF ISNULL(LTRIM(RTRIM(@ExistingSequence)), '') = ''
    BEGIN

        UPDATE TRAINUPDATEDDATA
        SET
            COACH_SEQUENCE = @SelectedSequence,
            MERGED_POS = @Position,
            MERGED_TRAIN = @SelectedTrainNumber,
            MergedTrainEnglish = @MergedTrainEnglish,
            MergedTrainHindi = @MergedTrainHindi,
            MergedTrainRegional = @MergedTrainRegional
        WHERE TRAIN_NUMBER = @MergingTrainNumber;

        IF @@ROWCOUNT > 0
            SELECT 1 AS Result;
        ELSE
            SELECT 0 AS Result;

        RETURN;
    END;

    -- =====================================================
    -- MERGING TRAIN ALREADY HAS COACHES
    -- Merge according to position
    -- =====================================================

    IF @Position IS NULL OR @Position <= 0
    BEGIN
        SELECT 0 AS Result;
        RETURN;
    END;

    ;WITH CoachList AS
    (
        SELECT
            value AS Coach,
            ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS Position
        FROM STRING_SPLIT(@ExistingSequence, '-')
        WHERE LTRIM(RTRIM(value)) <> ''
    )
    SELECT @FinalSequence =
        STRING_AGG(Coach, '-')
    FROM CoachList
    WHERE Position <= @Position;

    IF ISNULL(LTRIM(RTRIM(@FinalSequence)), '') = ''
    BEGIN
        SELECT 0 AS Result;
        RETURN;
    END;

    -- Append selected train coaches
    SET @FinalSequence =
        @FinalSequence + '-' + @SelectedSequence;

    -- Update merging train
    UPDATE TRAINUPDATEDDATA
    SET
        COACH_SEQUENCE = @FinalSequence,
        MERGED_POS = @Position,
        MERGED_TRAIN = @SelectedTrainNumber,
        MergedTrainEnglish = @MergedTrainEnglish,
        MergedTrainHindi = @MergedTrainHindi,
        MergedTrainRegional = @MergedTrainRegional
    WHERE TRAIN_NUMBER = @MergingTrainNumber;

    IF @@ROWCOUNT > 0
        SELECT 1 AS Result;
    ELSE
        SELECT 0 AS Result;
END;