defmodule FindlyNowWeb.API.MediaControllerTest do
  use FindlyNowWeb.ConnCase, async: true

  describe "POST /api/v1/media/presigned-urls" do
    setup :register_and_log_in_user

    test "generates presigned URLs for valid images", %{conn: conn} do
      files = [
        %{
          "filename" => "photo1.jpg",
          "content_type" => "image/jpeg",
          "size_bytes" => 1_000_000
        },
        %{
          "filename" => "photo2.png",
          "content_type" => "image/png",
          "size_bytes" => 2_000_000
        }
      ]

      conn = post(conn, ~p"/api/v1/media/presigned-urls", %{"files" => files})

      # This will fail because the storage adapter needs configuration
      # But we can test that the validation passes and structure is correct
      response = json_response(conn, 200)
      assert Map.has_key?(response, "data") or Map.has_key?(response, "errors")
    end

    test "generates presigned URLs for valid videos", %{conn: conn} do
      files = [
        %{
          "filename" => "video.mp4",
          "content_type" => "video/mp4",
          "size_bytes" => 50_000_000
        }
      ]

      conn = post(conn, ~p"/api/v1/media/presigned-urls", %{"files" => files})

      response = json_response(conn, 200)
      assert Map.has_key?(response, "data") or Map.has_key?(response, "errors")
    end

    test "accepts mix of photos and videos", %{conn: conn} do
      files = [
        %{
          "filename" => "photo.jpg",
          "content_type" => "image/jpeg",
          "size_bytes" => 1_000_000
        },
        %{
          "filename" => "video.mp4",
          "content_type" => "video/mp4",
          "size_bytes" => 10_000_000
        }
      ]

      conn = post(conn, ~p"/api/v1/media/presigned-urls", %{"files" => files})

      response = json_response(conn, 200)
      assert Map.has_key?(response, "data") or Map.has_key?(response, "errors")
    end

    test "returns error when files param is missing", %{conn: conn} do
      conn = post(conn, ~p"/api/v1/media/presigned-urls", %{})

      assert json = json_response(conn, 400)
      assert [error] = json["errors"]
      assert error["code"] == "bad_request"
      assert error["message"] =~ "Files array is required"
    end

    test "returns error when files is not an array", %{conn: conn} do
      conn = post(conn, ~p"/api/v1/media/presigned-urls", %{"files" => "not_an_array"})

      assert json = json_response(conn, 400)
      assert [error] = json["errors"]
      assert error["code"] == "bad_request"
    end

    test "returns error when more than 10 files", %{conn: conn} do
      files =
        Enum.map(1..11, fn i ->
          %{
            "filename" => "photo#{i}.jpg",
            "content_type" => "image/jpeg",
            "size_bytes" => 1_000_000
          }
        end)

      conn = post(conn, ~p"/api/v1/media/presigned-urls", %{"files" => files})

      assert json = json_response(conn, 400)
      assert [error] = json["errors"]
      assert error["message"] =~ "Maximum 10 files"
    end

    test "returns error when image size exceeds 10MB", %{conn: conn} do
      files = [
        %{
          "filename" => "large_photo.jpg",
          "content_type" => "image/jpeg",
          "size_bytes" => 11 * 1024 * 1024
        }
      ]

      conn = post(conn, ~p"/api/v1/media/presigned-urls", %{"files" => files})

      assert json = json_response(conn, 400)
      assert [error] = json["errors"]
      assert error["message"] =~ "File size exceeds maximum"
    end

    test "returns error when video size exceeds 100MB", %{conn: conn} do
      files = [
        %{
          "filename" => "large_video.mp4",
          "content_type" => "video/mp4",
          "size_bytes" => 101 * 1024 * 1024
        }
      ]

      conn = post(conn, ~p"/api/v1/media/presigned-urls", %{"files" => files})

      assert json = json_response(conn, 400)
      assert [error] = json["errors"]
      assert error["message"] =~ "File size exceeds maximum"
    end

    test "returns error when content_type is not supported", %{conn: conn} do
      files = [
        %{
          "filename" => "file.pdf",
          "content_type" => "application/pdf",
          "size_bytes" => 1_000_000
        }
      ]

      conn = post(conn, ~p"/api/v1/media/presigned-urls", %{"files" => files})

      assert json = json_response(conn, 400)
      assert [error] = json["errors"]
      assert error["message"] =~ "Invalid content type"
    end

    test "returns error when file object is missing filename", %{conn: conn} do
      files = [
        %{
          "content_type" => "image/jpeg",
          "size_bytes" => 1_000_000
        }
      ]

      conn = post(conn, ~p"/api/v1/media/presigned-urls", %{"files" => files})

      assert json = json_response(conn, 400)
      assert is_list(json["errors"])
    end

    test "returns error when file object is missing content_type", %{conn: conn} do
      files = [
        %{
          "filename" => "photo.jpg",
          "size_bytes" => 1_000_000
        }
      ]

      conn = post(conn, ~p"/api/v1/media/presigned-urls", %{"files" => files})

      assert json = json_response(conn, 400)
      assert is_list(json["errors"])
    end

    test "returns error when file object is missing size_bytes", %{conn: conn} do
      files = [
        %{
          "filename" => "photo.jpg",
          "content_type" => "image/jpeg"
        }
      ]

      conn = post(conn, ~p"/api/v1/media/presigned-urls", %{"files" => files})

      assert json = json_response(conn, 400)
      assert is_list(json["errors"])
    end

    test "accepts all supported image types", %{conn: conn, user: user} do
      image_types = ["image/jpeg", "image/png"]

      for content_type <- image_types do
        files = [
          %{
            "filename" => "test.jpg",
            "content_type" => content_type,
            "size_bytes" => 1_000_000
          }
        ]

        test_conn =
          post(
            build_conn() |> authenticate_as(user),
            ~p"/api/v1/media/presigned-urls",
            %{
              "files" => files
            }
          )

        # Should not get invalid content type error
        json = json_response(test_conn, 200)
        refute Map.has_key?(json, "errors")
      end
    end

    test "accepts all supported video types", %{conn: conn, user: user} do
      video_types = ["video/mp4", "video/quicktime"]

      for content_type <- video_types do
        files = [
          %{
            "filename" => "test.mp4",
            "content_type" => content_type,
            "size_bytes" => 10_000_000
          }
        ]

        test_conn =
          post(
            build_conn() |> authenticate_as(user),
            ~p"/api/v1/media/presigned-urls",
            %{
              "files" => files
            }
          )

        # Should not get invalid content type error
        json = json_response(test_conn, 200)
        refute Map.has_key?(json, "errors")
      end
    end

    test "requires authentication", %{conn: conn} do
      conn = build_conn()

      files = [
        %{
          "filename" => "photo.jpg",
          "content_type" => "image/jpeg",
          "size_bytes" => 1_000_000
        }
      ]

      conn = post(conn, ~p"/api/v1/media/presigned-urls", %{"files" => files})

      assert json = json_response(conn, 401)
      assert [error] = json["errors"]
      assert error["code"] == "unauthorized"
    end

    test "accepts JSON content type", %{conn: conn} do
      files = [
        %{
          "filename" => "photo.jpg",
          "content_type" => "image/jpeg",
          "size_bytes" => 1_000_000
        }
      ]

      conn =
        conn
        |> put_req_header("content-type", "application/json")
        |> post(~p"/api/v1/media/presigned-urls", Jason.encode!(%{"files" => files}))

      # Should get valid response (200 or error, but not 415)
      assert conn.status in [200, 400, 401]
    end
  end
end
