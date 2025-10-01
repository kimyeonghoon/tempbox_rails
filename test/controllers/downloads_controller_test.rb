require "test_helper"

class DownloadsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @upload = Upload.create!(
      expires_in: 1,
      file_count: 1,
      total_size: 100
    )
    @upload.files.attach(
      io: File.open('test/fixtures/files/test.txt'),
      filename: 'test.txt',
      content_type: 'text/plain'
    )
  end

  test "should show download page" do
    get download_url(@upload.download_id)
    assert_response :success
    assert_select "h1", "파일 다운로드"
    assert_select "p.font-mono", @upload.download_id
  end

  test "should download zip file" do
    get download_file_url(@upload.download_id)
    assert_response :success
    assert_equal 'application/zip', response.content_type
    assert_match /#{@upload.download_id}\.zip/, response.headers['Content-Disposition']
  end

  test "should show expired page for expired upload" do
    @upload.update_column(:expires_at, 1.hour.ago)
    get download_url(@upload.download_id)
    assert_response :gone
    assert_match /만료/, response.body
  end

  test "should redirect when downloading expired upload" do
    @upload.update_column(:expires_at, 1.hour.ago)
    get download_file_url(@upload.download_id)
    assert_redirected_to download_path(@upload.download_id)
  end

  test "should return 404 for invalid download_id" do
    get download_url('XXXXX')
    assert_response :not_found
  end
end
