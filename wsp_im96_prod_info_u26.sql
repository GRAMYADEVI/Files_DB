USE wrkenv02
GO
IF OBJECT_ID('WSP_IM96_PROD_INFO_U26') IS NOT NULL
BEGIN
    DROP PROC WSP_IM96_PROD_INFO_U26
    IF OBJECT_ID('WSP_IM96_PROD_INFO_U26') IS NOT NULL
        PRINT '<<< FAILED DROPPING PROCEDURE WSP_IM96_PROD_INFO_U26 >>>'
    ELSE
        PRINT '<<< DROPPED PROCEDURE WSP_IM96_PROD_INFO_U26 >>>'
END
GO

CREATE PROC WSP_IM96_PROD_INFO_U26 (
  @last_run_dtm         datetime
 ,@cut_off_dtm          datetime
 ,@loop_logic_size      integer
 ,@cursor_trans_size    integer
 ,@full_sweep_ind       char(1)
 ,@last_row_process_dtm datetime    OUTPUT
 ,@start_dtm            datetime
 ,@job_id               char(8)
 ,@stored_proc_name     char(30)
 ,@loop_ind             char(1)     OUTPUT
 ,@rows_processed       integer     OUTPUT
)
WITH RECOMPILE
AS

/***********************************************************************
 *
 *  Store Procedure Name : WSP_IM96_PROD_INFO_U26
 *  Date Written         : 05/02/2012
 *  Author               : Cognizant - Jerome
 *  System               : Facets
 *  Subsystem            : none
 *  Purpose/Description  : This stored procedure updates CSPI_MMDD_EFF_YR_DESC
 *                         in WKT_IM96_PROD_INFO table for voided records.
 *  Input                : @last_run_dtm       datetime
 *                         @cut_off_dtm        datetime
 *                         @loop_logic_size    integer
 *                         @cursor_trans_size  integer
 *                         @full_sweep_ind     char(1)
 *                         @start_dtm          datetime
 *                         @job_id             char(8)
 *                         @stored_proc_name   char(30)
 *  Output               : @last_row_process_dtm datetime OUTPUT
 *                         @loop_ind             char(1)  OUTPUT
 *                         @rows_processed       int      OUTPUT
 *  Called From          : SSP_COMMON_MAIN with IM96DP01/IM96DP02 job parameter.
 *  Procedure Called     : none
 *  Error Raised         :
 *  Return Status        : @success
 *                         @failure
 *  Source Code File     : wsp_im96_prod_info_u26.sql
 *
 *--------------------------------------------------------------------
 *
 *  Revision History:
 *  Name               Date         Description
 *  ----               ----         -----------
 *  Cognizant-Jerome  05/21/2012    Initial Version.
 *  Cognizant-Bhuvana  08/31/2012   Added criteria to exclude the calculation of Benefit
 *                                  code effective date for Calendar Year Groups
 ***********************************************************************/
BEGIN

  DECLARE
    @error_msg  varchar(255)
   ,@sysdate    datetime
   ,@proc_error integer
   ,@error      integer
   ,@rowcount   integer
   ,@success    integer
   ,@failure    integer
   ,@error_id   varchar(8)
   ,@rowselect  integer

  /*****************Initialize the local variables****************/
  SELECT
    @error_msg = 'Failed to update AIAI_PCP_REQ_IND into WKT_IM96_PROD_INFO  - ' + @stored_proc_name
   ,@sysdate   = getdate()
   ,@success   = 0
   ,@failure   = 1
   ,@error_id  = 'IM96ER92'
   ,@rowselect = @loop_logic_size   -- This parameter is passed from MAIN.
   ,@rowcount  = @loop_logic_size   -- This parameter is passed from MAIN.


  /***************************************************************/
  SET ROWCOUNT @rowselect

  UPDATE wrkenv02..WKT_IM96_PROD_INFO
  SET CSPI_MMDD_EFF_YR_DESC = ISNULL((SELECT CONVERT(VARCHAR,MIN(PROD.CSPI_EFF_DT),112)
                              FROM
                                wrkenv02..WKT_IM96_PROD_INFO PROD
                              WHERE
                                  PROD.GRGR_CK = IM96.GRGR_CK
                              AND PROD.CSPI_ID = IM96.CSPI_ID
                              AND PROD.PDPD_ID = IM96.PDPD_ID
                              AND PROD.CALENDAR_FLAG <> 'Y'
                              AND RIGHT(('0' + CONVERT(VARCHAR(4),PROD.CSPI_PDPD_BEG_MMDD)),4) = RIGHT(CONVERT(VARCHAR,PROD.CSPI_EFF_DT,112),4)
                              ),'')
  ,UPDATE_NBR = 2
  FROM
      wrkenv02..WKT_IM96_PROD_INFO IM96
  WHERE
      IM96.CSPI_EFF_DT = IM96.CSPI_TERM_DT
  AND IM96.CALENDAR_FLAG <> 'Y'
  AND IM96.UPDATE_NBR <> 2


  /****************Error Handling*********************************/
  SELECT @rowcount = @@rowcount
        ,@error    = @@error
        ,@rows_processed = @@rowcount

   IF (@error <> 0)
   BEGIN
      EXEC lkpenv02..TRP_REGISTER_ERROR_MESSAGE
           @MESSAGE_ID           = 9999
          ,@SEVERITY             = 0
          ,@JOB_ID               = @job_id
          ,@METHOD               = @stored_proc_name
          ,@USER_DEFINED_MESSAGE = @error_msg
          ,@VENDOR_MESSAGE_ID    = @error
          ,@PROCESS_NAME         = @error_id

      SET ROWCOUNT 0
      RETURN @failure
   END
  /***************************************************************/
  IF (@rowcount < @loop_logic_size)
  BEGIN
     SELECT @loop_ind = "Y"
  END

  /***************************************************************/
  SET ROWCOUNT 0
  RETURN @success

END
GO

IF OBJECT_ID('WSP_IM96_PROD_INFO_U26') IS NOT NULL
    PRINT '<<< CREATED STORED PROCEDURE WSP_IM96_PROD_INFO_U26 >>>'
ELSE
    PRINT '<<< FAILED TO CREATE STORED PROCEDURE WSP_IM96_PROD_INFO_U26 >>>'
GO
