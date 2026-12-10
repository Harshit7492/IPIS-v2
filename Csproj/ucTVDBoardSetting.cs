using DataBaseHandler;
using DataModel;
using Global_Data;
using Helper;
using LogManager;

namespace IPIS
{
    public partial class ucTVDBoardSetting : UserControl
    {
        public event EventHandler<eventInfo> OnEvent;
        private int _boardid = 0;

        public ucTVDBoardSetting()
        {
            InitializeComponent();
        }

        private void ucTVDBoardSetting_Load(object sender, EventArgs e)
        {
            LoadConfig(0);
        }

        private IEnumerable<Control> GetAllControls(Control c)
        {
            foreach (Control child in c.Controls)
            {
                foreach (var gc in GetAllControls(child))
                    yield return gc;

                yield return child;
            }
        }

        private string _currentBoardName = string.Empty;
        private bool _softReset;

        private void LoadConfig(int boardId)
        {
            try
            {
                lblboardHeader.Text = Appdata.currentnodename;

                flow_layout_language.Controls.Clear();
                string[] langs = GlobalData._lstAdminSetting.STATION_LANGUAGES.Split('+');
                foreach (var lang in langs)
                {
                    CheckBox chk = new CheckBox();
                    chk.Text = lang;
                    chk.Name = "chk_" + lang;
                    chk.AutoSize = true;

                    flow_layout_language.Controls.Add(chk);
                }

                foreach (var combo in GetAllControls(this).OfType<ComboBox>())
                {
                    combo.DropDownStyle = ComboBoxStyle.DropDownList;
                }

                cmbDelayTime.SelectedIndex = 0;
                if (cmbNoOfLine.Items.Count > 0)
                    cmbNoOfLine.SelectedIndex = 0;
                chkShowCoaches.Checked = false;
                chkShowManualMessages.Checked = true;
                _softReset = false;

                this.BeginInvoke(new Action(() =>
                {
                    txtIpConfig.Focus();
                }));

                var boardList = _dbService.GET_BOARD_SETTING(0);
                if (boardList != null)
                {
                    List<BoardSettingInfo> _data = null;
                    if (Appdata.BOARD_ID > 0)
                    {
                        var boardById = boardList.FirstOrDefault(x => x.BOARD_ID == Appdata.BOARD_ID);
                        if (boardById != null)
                            _data = new List<BoardSettingInfo> { boardById };
                    }
                    if (_data == null)
                    {
                        if (Appdata.IsParent)
                            _data = boardList.Where(x => x.NODE_ID == Appdata.currentnodeid).ToList();
                        else
                            _data = boardList.Where(x => x.NODE_ID == Appdata.currentnodeid && x.HUB_ID == Appdata.parentNodeID).ToList();
                    }

                    if (_data.Count() > 0)
                    {
                        var board = _data.FirstOrDefault();
                        _currentBoardName = board.BOARD_NAME ?? string.Empty;
                        _boardid = board.BOARD_ID;
                        chkIsActive.Checked = board.IsActive == 1;
                        txtIpConfig.Text = board.BOARD_IP;
                        txtLocation.Text = board.BOARD_LOCATION;
                        string delayText = board.DELAYTIME.ToString();
                        if (cmbDelayTime.Items.Contains(delayText))
                            cmbDelayTime.SelectedItem = delayText;
                        else if (cmbDelayTime.Items.Count > 0)
                            cmbDelayTime.SelectedIndex = 0;

                        _softReset = board.RST_Soft_Reset;

                        int lineCount = board.BOARD_LINE > 0 ? board.BOARD_LINE : board.TVLineCount;
                        string lineText = lineCount.ToString();
                        if (cmbNoOfLine.Items.Contains(lineText))
                            cmbNoOfLine.SelectedItem = lineText;
                        else if (cmbNoOfLine.Items.Count > 0)
                            cmbNoOfLine.SelectedIndex = 0;

                        chkShowCoaches.Checked = board.ShowCoaches;
                        chkShowManualMessages.Checked = board.ShowManualMessages;

                        string[] languages = (board.LANGUAGES ?? string.Empty).Split('+');
                        foreach (Control c in flow_layout_language.Controls)
                        {
                            if (c is CheckBox chk)
                            {
                                chk.Checked = languages.Contains(chk.Text);
                            }
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                LoggerService.Logger.Error(ex, ex.Message);
            }
        }

        private void btnSave_Click(object sender, EventArgs e)
        {
            try
            {
                var selectedLangs = flow_layout_language.Controls
                                    .OfType<CheckBox>()
                                    .Where(c => c.Checked)
                                    .Select(c => c.Text)
                                    .ToList();

                if (string.IsNullOrEmpty(Appdata.boardName))
                    Appdata.boardName = !string.IsNullOrEmpty(Appdata.currentnodename) ? Appdata.currentnodename : _currentBoardName;

                if (string.IsNullOrEmpty(txtIpConfig.Text))
                {
                    txtIpConfig.Focus();
                    MessageBox.Show("Please input board IP!!", "vardaan electronics", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                    return;
                }
                else if (string.IsNullOrEmpty(txtLocation.Text))
                {
                    txtLocation.Focus();
                    MessageBox.Show("Please input installed location!!", "vardaan electronics", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                    return;
                }
                else if (selectedLangs.Count == 0)
                {
                    MessageBox.Show("Please select at least one language!!", "vardaan electronics", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                    return;
                }

                string finalLang = string.Join("+", selectedLangs);
                string finalplateforms = "All";

                int noOfLines = int.TryParse(cmbNoOfLine.Text, out int parsedLines) ? parsedLines : 4;
                int delaySeconds = int.TryParse(cmbDelayTime.Text, out int parsedDelay) ? parsedDelay : 5;

                BoardSetting _model = new BoardSetting
                {
                    HubId = Appdata.parentNodeID,
                    NodeID = Appdata.childNodeID,
                    BoardName = Appdata.boardName,
                    BoardId = _boardid,
                    Boardip = txtIpConfig.Text,
                    BoardLine = noOfLines,
                    BoardLocation = txtLocation.Text,
                    PfNo = 0,
                    SELECTED_PF = finalplateforms,
                    Languages = finalLang,
                    BoardMessage = "",
                    DisplayEffect = "",
                    FontSize = 0,
                    BoardSize = string.Empty,
                    delayedTime = delaySeconds,
                    ScrollingSpeed = "",
                    DisplayType = "",
                    IsActive = chkIsActive.Checked ? 1 : 0,
                    Intensity = 0,
                    RST_Soft_Reset = _softReset,
                    DTO = "",
                    MODULE_IPS = null,
                    ShowTime = false,
                    ShowCoaches = chkShowCoaches.Checked,
                    ShowManualMessages = chkShowManualMessages.Checked
                };
                string result = _dbService.SaveOrUpdateBoardSetting(_model);
                if (!string.IsNullOrEmpty(result))
                {
                    MessageBox.Show(result, "vardaan electronics", MessageBoxButtons.OK, MessageBoxIcon.Information);
                    OnEvent?.Invoke(this, new eventInfo("HubConfigSaved", result, this.Name, true));
                }
                else
                    MessageBox.Show("Operation failed. Please try again.", "Error", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
            catch (Exception ex)
            {
                LoggerService.Logger.Error(ex, ex.Message);
            }
        }

        private void btndelete_Click(object sender, EventArgs e)
        {
            DialogResult result = MessageBox.Show($"Are you sure you want to delete?",
                     "Confirm Delete", MessageBoxButtons.YesNo, MessageBoxIcon.Warning);

            if (result == DialogResult.Yes)
            {
                string query = $"DELETE FROM BOARDSETTING WHERE BOARD_ID ={Appdata.BOARD_ID}";
                string resultt = _dbService.QuerySingleOrDefault(query);
                OnEvent?.Invoke(this, new eventInfo("HubConfigSaved", resultt, this.Name, true));
            }
        }

        private void btn_close_Click(object sender, EventArgs e)
        {
            OnEvent?.Invoke(this, new eventInfo("HubConfigSaved", string.Empty, this.Name, true));
        }

        private void btnReset_Click(object sender, EventArgs e)
        {
            LoadConfig(0);
        }
    }
}